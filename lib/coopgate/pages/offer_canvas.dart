import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../infra/route_cask.dart';
import '../infra/safari_cloak.dart';
import '../infra/push_hub.dart';
import '../infra/net_feel.dart';
import 'offline_hall.dart';
import 'shell_patches.dart';

/// Full-screen WebView shell for the gray flow. Loads the offer URL, keeps
/// the viewport native (zoom lock, tap polish, inset guard, inline media) and
/// handles offline / redirect-loop / cold-start-push recovery.
class OfferCanvas extends StatefulWidget {
  const OfferCanvas({
    super.key,
    required this.url,
    required this.vault,
    required this.scout,
    required this.pulse,
    required this.agent,
    this.coldLaunch = false,
  });

  final String url;
  final RouteCask vault;
  final NetFeel scout;
  final PushHub pulse;
  final SafariCloak agent;
  final bool coldLaunch;

  @override
  State<OfferCanvas> createState() => _OfferCanvasState();
}

/// Delay ladder used after a rotation event: WKWebView keeps the previous
/// viewport width for a few hundred milliseconds, so we poke resize a handful
/// of times as the native frame settles instead of waiting for the site's own
/// debouncer.
const List<int> _rotationNudgeMs = <int>[52, 187, 341, 618, 903];

/// Beat delay between the final `pageFinished` reflow and the cold-start
/// reload — long enough for immersive mode to actually take effect.
const Duration _postLoadBeat = Duration(milliseconds: 1070);

/// Cold-launch stagger before the initial `loadRequest` — lets immersive mode
/// finish transitioning so the WebView measures the correct viewport.
const Duration _coldSettleDelay = Duration(milliseconds: 430);

class _OfferCanvasState extends State<OfferCanvas> with WidgetsBindingObserver {
  late final WebViewController _controller;
  StreamSubscription<List<ConnectivityResult>>? _networkSubscription;
  bool _viewportReady = false;
  bool _coldReloadIssued = false;
  bool _offlineShown = false;
  int _redirectAttempts = 0;
  String? _lastMainUrl;
  Timer? _metricsDebounce;
  Size? _lastMetricsSize;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pinChrome();
    _controller = _buildController();
    _wireExternalEvents();
    _kickoff();
  }

  // ── Setup ──────────────────────────────────────────────────────────────

  void _pinChrome() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  WebViewController _buildController() {
    final PlatformWebViewControllerCreationParams params;
    if (Platform.isIOS) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
        javaScriptCanOpenWindowsAutomatically: true,
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }
    final controller = WebViewController.fromPlatformCreationParams(
      params,
      onPermissionRequest: (request) => request.grant(),
    );
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setUserAgent(widget.agent.userAgent)
      ..enableZoom(false)
      ..setNavigationDelegate(_navigation());
    final platform = controller.platform;
    if (platform is WebKitWebViewController) {
      platform.setAllowsBackForwardNavigationGestures(true);
    }
    return controller;
  }

  void _wireExternalEvents() {
    widget.pulse.onDestination = _navigateFromPush;
    _networkSubscription = widget.scout.changes.listen((states) {
      final allOff = states.every((state) => state == ConnectivityResult.none);
      // Connectivity definitively gone — show offline immediately, no DNS
      // probe (a probe hangs for seconds while offline and lets the WebView
      // render its built-in error page first).
      if (allOff) _goOffline();
    });
  }

  void _kickoff() {
    if (widget.coldLaunch) {
      unawaited(_settleColdViewport());
    } else {
      _viewportReady = true;
      _controller.loadRequest(Uri.parse(widget.url));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePending());
  }

  void _navigateFromPush(String url) {
    final uri = Uri.tryParse(url);
    if (!mounted || uri == null || !uri.hasScheme) return;
    _controller.loadRequest(uri);
  }

  Future<void> _settleColdViewport() async {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    // Let immersive mode settle in the ACTUAL orientation before mounting so
    // WKWebView measures the correct viewport. No landscape nudge (that made
    // cold-start push links open sideways then flip).
    await Future<void>.delayed(_coldSettleDelay);
    if (!mounted) return;
    setState(() => _viewportReady = true);
    await _controller.loadRequest(Uri.parse(widget.url));
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    setState(() {});
    final size = View.of(context).physicalSize;
    final previous = _lastMetricsSize;
    _lastMetricsSize = size;
    if (previous == null) return;
    final wasPortrait = previous.width < previous.height;
    final nowPortrait = size.width < size.height;
    if (wasPortrait == nowPortrait) return;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _metricsDebounce?.cancel();
    _pokeReflow(_rotationNudgeMs);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _consumePending();
  }

  Future<void> _consumePending() async {
    final value = await widget.vault.consumePushUrl();
    if (value == null) return;
    final uri = Uri.tryParse(value);
    if (!mounted || uri == null || !uri.hasScheme) return;
    await _controller.loadRequest(uri);
  }

  // ── Injection helpers ──────────────────────────────────────────────────

  Future<void> _run(String source) =>
      _controller.runJavaScript(source).catchError((_) {});

  void _pokeReflow(List<int> delaysMs) {
    for (final ms in delaysMs) {
      Timer(Duration(milliseconds: ms), () {
        if (!mounted) return;
        _run(coopResizePoke);
      });
    }
    _metricsDebounce = Timer(const Duration(milliseconds: 405), () {
      if (!mounted) return;
      _applyEssentialInjections();
    });
  }

  void _applyEssentialInjections() {
    _run(coopShellBundle);
  }

  void _applyAllInjections() {
    _run(coopShellBundle);
  }

  // ── Navigation delegate ────────────────────────────────────────────────

  NavigationDelegate _navigation() {
    return NavigationDelegate(
      onPageStarted: (url) {
        _lastMainUrl = url;
      },
      onPageFinished: (_) {
        _redirectAttempts = 0;
        _applyAllInjections();
        Future<void>.delayed(_postLoadBeat, _finaliseAfterLoad);
      },
      onWebResourceError: _handleResourceError,
      onNavigationRequest: _handleNavigationRequest,
    );
  }

  Future<void> _finaliseAfterLoad() async {
    if (!mounted) return;
    setState(() {});
    await _run(coopResizePoke);
    _run(coopShellBundle);
    if (widget.coldLaunch && !_coldReloadIssued) {
      _coldReloadIssued = true;
      await _controller.reload();
    }
  }

  static const Set<String> _passThroughSchemes = <String>{
    'http',
    'https',
    'about',
    'data',
    'blob',
  };

  NavigationDecision _handleNavigationRequest(NavigationRequest request) {
    final raw = request.url.trim();
    // WKWebView reports some 302 hops with an empty or relative URL.
    // Cancelling those hops is what made partner redirects look "stuck".
    if (raw.isEmpty) return NavigationDecision.navigate;
    final uri = Uri.tryParse(raw) ?? Uri.tryParse(Uri.encodeFull(raw));
    if (uri == null) return NavigationDecision.navigate;
    final scheme = uri.scheme.toLowerCase();
    if (scheme.isEmpty || _passThroughSchemes.contains(scheme)) {
      if (request.isMainFrame) _lastMainUrl = raw;
      return NavigationDecision.navigate;
    }
    unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
    return NavigationDecision.prevent;
  }

  void _handleResourceError(WebResourceError error) {
    // -999 = cancelled (a new navigation superseded this one).
    if (error.errorCode == -999) return;
    // WKWebView sometimes reports isForMainFrame as null for the main
    // navigation — treat null as main-frame so a real load failure is never
    // silently swallowed (that left the app "frozen").
    final mainFrame = error.isForMainFrame ?? true;
    final description = error.description.toLowerCase();
    final isRedirectLoop = error.errorCode == -1007 ||
        description.contains('too_many_redirects') ||
        description.contains('too many redirects');
    if (isRedirectLoop &&
        _lastMainUrl != null &&
        _redirectAttempts < 3) {
      _redirectAttempts++;
      _controller.loadRequest(Uri.parse(_lastMainUrl!));
      return;
    }
    if (!mainFrame) return;
    unawaited(_showOfflineAfterProbe());
  }

  // ── Offline routing ────────────────────────────────────────────────────

  /// Confirms the outage with a reachability probe (WebView load errors can
  /// be transient) before routing to the offline screen.
  Future<void> _showOfflineAfterProbe() async {
    if (_offlineShown) return;
    var online = true;
    try {
      online = await widget.scout.canReachNetwork();
    } catch (_) {
      online = false;
    }
    if (online) return;
    await _goOffline();
  }

  /// Routes to the offline screen immediately (no probe). Guarded so multiple
  /// triggers cannot double-push.
  Future<void> _goOffline() async {
    if (_offlineShown || !mounted) return;
    _offlineShown = true;
    final currentUrl = await _readCurrentUrl();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OfflineHall(
          scout: widget.scout,
          retryBuilder: (_) => OfferCanvas(
            url: currentUrl,
            vault: widget.vault,
            scout: widget.scout,
            pulse: widget.pulse,
            agent: widget.agent,
          ),
        ),
      ),
    );
  }

  Future<String> _readCurrentUrl() async {
    try {
      return await _controller.currentUrl() ?? widget.url;
    } catch (_) {
      return widget.url;
    }
  }

  // ── Teardown ───────────────────────────────────────────────────────────

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _metricsDebounce?.cancel();
    _networkSubscription?.cancel();
    widget.pulse.onDestination = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.of(context).viewPadding;
    // Respect notch/Dynamic Island (top + sides) AND the home indicator
    // (bottom) in BOTH orientations. Cold-start uses viewPadding (never
    // EdgeInsets.zero) so the bottom inset is not lost while immersive mode
    // settles.
    final padding = EdgeInsets.only(
      top: safe.top,
      bottom: safe.bottom,
      left: safe.left,
      right: safe.right,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: !_viewportReady
            ? const ColoredBox(color: Colors.black)
            : Padding(
                padding: padding,
                child: WebViewWidget(controller: _controller),
              ),
      ),
    );
  }
}
