import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../yard/chips.dart';
import '../yard/tint.dart';

/// In-app document viewer for the bundled privacy / support HTML.
///
/// Loads the local asset as a string (no network), with JavaScript disabled
/// and any attempt to leave the document blocked. [canonicalUrl] is the
/// public address shown to the player; it is never fetched.
class FolioPage extends StatefulWidget {
  const FolioPage({
    super.key,
    required this.title,
    required this.url,
    required this.offlineAsset,
  });

  final String title;
  final String url;
  final String offlineAsset;

  String get canonicalUrl => url;

  @override
  State<FolioPage> createState() => _FolioPageState();
}

class _FolioPageState extends State<FolioPage> {
  WebViewController? _sheet;
  bool _busy = true;
  String? _fault;

  @override
  void initState() {
    super.initState();
    _mountDocument();
  }

  Future<void> _mountDocument() async {
    try {
      final markup = await rootBundle.loadString(widget.offlineAsset);
      if (!mounted) return;
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.disabled)
        ..setBackgroundColor(Colors.white)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (mounted) setState(() => _busy = false);
            },
            onNavigationRequest: (request) {
              // Stay inside the bundled document. External / http(s) hops
              // are rejected so this never acts as a general browser.
              final u = request.url;
              final local = u.startsWith('about:') ||
                  u.startsWith('data:') ||
                  u.startsWith('file:');
              return local
                  ? NavigationDecision.navigate
                  : NavigationDecision.prevent;
            },
          ),
        );
      await controller.loadHtmlString(markup);
      if (!mounted) return;
      setState(() => _sheet = controller);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _fault = 'Could not open this document.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                children: [
                  RoundGlyph(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontFamily: 'Baloo2',
                            fontWeight: FontWeight.w700,
                            fontSize: 22,
                            color: Colors.black,
                          ),
                        ),
                        if (widget.url.isNotEmpty)
                          Text(
                            widget.canonicalUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Quicksand',
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              color: Colors.black45,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFEEEEEE)),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_fault != null) {
      return Center(
        child: Text(
          _fault!,
          style: const TextStyle(
            fontFamily: 'Quicksand',
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      );
    }
    final sheet = _sheet;
    return Stack(
      children: [
        if (sheet != null)
          ColoredBox(
            color: Colors.white,
            child: WebViewWidget(controller: sheet),
          ),
        if (_busy)
          const Center(
            child: CircularProgressIndicator(color: YardTint.gold),
          ),
      ],
    );
  }
}
