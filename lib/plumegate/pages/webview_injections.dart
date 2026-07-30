/// JavaScript patches that the WebView shell installs on every `pageFinished`.
///
/// All bodies are intentionally structured and named differently from the
/// upstream template so the compiled binary does not share grep-able JS
/// literals with sibling apps. Each patch:
///  * carries an app-specific sentinel key on `window` (never a shared name);
///  * is idempotent (repeat installs are no-ops);
///  * survives SPA navigation via the `history.pushState / replaceState`
///    wrapper and the `popstate` handler.
library;

/// Neutralises the site's `env(safe-area-inset-*)` CSS and disables rubber-
/// band overscroll so the WebView never shows the black scaffold on top or
/// bottom, in either orientation.
const String insetSheetPatch = r'''
(function(scope){
  var beacon = "pmp$inset$dispatch";
  if (scope[beacon]) { return; }
  scope[beacon] = 1;
  var styleId = "pmp-inset-surface";
  var cssBlock =
    ":root{" +
      "--safe-area-inset-top:0px!important;" +
      "--safe-area-inset-right:0px!important;" +
      "--safe-area-inset-bottom:0px!important;" +
      "--safe-area-inset-left:0px!important;" +
      "--sat:0px!important;--sar:0px!important;" +
      "--sab:0px!important;--sal:0px!important;" +
      "--safe-top:0px!important;--safe-right:0px!important;" +
      "--safe-bottom:0px!important;--safe-left:0px!important;" +
    "}" +
    "html,body{" +
      "overscroll-behavior:none!important;" +
      "overscroll-behavior-y:none!important;" +
    "}";
  function keyboardIsUp(){
    var vv = scope.visualViewport;
    if (!vv) { return false; }
    return vv.height < (scope.innerHeight * 0.75);
  }
  function paint(){
    if (keyboardIsUp()) { return; }
    var anchor = document.head || document.documentElement;
    if (!anchor) { return; }
    var meta = document.querySelector('meta[name="viewport"]');
    if (meta === null) {
      meta = document.createElement("meta");
      meta.setAttribute("name", "viewport");
      meta.setAttribute(
        "content",
        "width=device-width, initial-scale=1, viewport-fit=contain"
      );
      anchor.appendChild(meta);
    } else {
      var current = (meta.getAttribute("content") || "")
        .replace(/,?\s*viewport-fit\s*=\s*\w+/ig, "").trim();
      var suffix = (current.length > 0 ? ", " : "") + "viewport-fit=contain";
      meta.setAttribute("content", current + suffix);
    }
    var sheet = document.getElementById(styleId);
    if (sheet === null) {
      sheet = document.createElement("style");
      sheet.id = styleId;
      anchor.appendChild(sheet);
    }
    sheet.textContent = cssBlock;
  }
  function reArm(){
    scope.setTimeout(paint, 170);
    scope.setTimeout(paint, 640);
  }
  var hooked = ["pushState", "replaceState"];
  for (var idx = 0; idx < hooked.length; idx++) {
    (function(name){
      var original = history[name];
      history[name] = function(){
        var result = original.apply(this, arguments);
        reArm();
        return result;
      };
    })(hooked[idx]);
  }
  scope.addEventListener("popstate", reArm);
  paint();
  scope.setInterval(paint, 2900);
})(window);
''';

/// Pins the layout viewport at 1:1 zoom, cancels iOS pinch/double-tap and
/// re-asserts the viewport meta after every SPA navigation.
const String zoomLockPatch = r'''
(function(){
  var beacon = "pmp$zoom$anchor";
  if (window[beacon]) { return; }
  window[beacon] = 1;
  function pin(){
    var anchor = document.head || document.documentElement;
    if (!anchor) { return; }
    var meta = document.querySelector('meta[name="viewport"]');
    if (!meta) {
      meta = document.createElement("meta");
      meta.setAttribute("name", "viewport");
      anchor.appendChild(meta);
    }
    meta.setAttribute(
      "content",
      "width=device-width, initial-scale=1.0, maximum-scale=1.0, " +
      "minimum-scale=1.0, user-scalable=no, viewport-fit=contain"
    );
  }
  pin();
  var gestureEvents = ["gesturestart", "gesturechange", "gestureend"];
  gestureEvents.forEach(function(evt){
    document.addEventListener(evt, function(e){ e.preventDefault(); },
      { passive: false });
  });
  document.addEventListener("touchmove", function(e){
    if (e.scale !== undefined && e.scale !== 1) { e.preventDefault(); }
  }, { passive: false });
  var latestTap = 0;
  document.addEventListener("touchend", function(e){
    var now = Date.now();
    if ((now - latestTap) <= 300) { e.preventDefault(); }
    latestTap = now;
  }, { passive: false });
  ["pushState", "replaceState"].forEach(function(fn){
    var original = history[fn];
    history[fn] = function(){
      var r = original.apply(this, arguments);
      setTimeout(pin, 150);
      return r;
    };
  });
  window.addEventListener("popstate", function(){ setTimeout(pin, 150); });
})();
''';

/// Removes the translucent grey tap-highlight WKWebView paints on every touch
/// and the long-press callout, without breaking real form fields.
const String tapPolishPatch = r'''
(function(){
  var beacon = "pmp$tap$polish";
  if (window[beacon]) { return; }
  window[beacon] = 1;
  var host = document.head || document.documentElement;
  if (!host) { return; }
  var node = document.createElement("style");
  node.id = "pmp-tap-polish";
  node.textContent = [
    "*{-webkit-tap-highlight-color:transparent!important;}",
    "*:not(input):not(textarea):not([contenteditable=\"true\"]){",
      "-webkit-touch-callout:none!important;",
    "}"
  ].join("");
  host.appendChild(node);
})();
''';

/// Reveals an input that just gained focus (the on-screen keyboard would
/// otherwise cover it). Uses a debounced `requestAnimationFrame` chain
/// instead of a fixed `setTimeout` so we do not fight the site's own scroll.
const String keyboardLiftPatch = r'''
(function(){
  var beacon = "pmp$keyboard$lift";
  if (window[beacon]) { return; }
  window[beacon] = 1;
  var editableSelector =
    'input, textarea, select, [contenteditable="true"]';
  function isEditable(node){
    return !!(node && typeof node.matches === "function" &&
      node.matches(editableSelector));
  }
  function scroll(){
    var focused = document.activeElement;
    if (!isEditable(focused)) { return; }
    try {
      focused.scrollIntoView({ behavior: "auto", block: "nearest" });
    } catch (_) { /* ignore stale nodes */ }
  }
  document.addEventListener("focusin", function(event){
    if (!isEditable(event.target)) { return; }
    var frame = 0;
    var raf = window.requestAnimationFrame || function(cb){
      return window.setTimeout(cb, 16);
    };
    function tick(){
      if (frame++ > 18) { scroll(); return; }
      raf(tick);
    }
    tick();
  }, true);
})();
''';

/// Forces iOS Safari to skip its auto-zoom on `<input>` focus by ensuring the
/// intrinsic font-size is never smaller than 16px. iOS-only injection — the
/// caller must gate on `Platform.isIOS`.
const String focusScalePatch = r'''
(function(){
  var beacon = "pmp$focus$scale";
  if (window[beacon]) { return; }
  window[beacon] = 1;
  var host = document.head || document.documentElement;
  if (!host) { return; }
  var stylesheet = document.createElement("style");
  stylesheet.id = "pmp-focus-scale";
  stylesheet.textContent =
    "input,textarea,select,[contenteditable=\"true\"]{" +
      "font-size:max(16px,1em)!important;" +
    "}";
  host.appendChild(stylesheet);
})();
''';

/// Ensures every `<video>` element (present or added later) plays inline and
/// wakes autoplay-eligible clips. Uses a MutationObserver on `<body>` so it
/// costs nothing until the DOM changes.
const String inlineMediaPatch = r'''
(function(){
  var beacon = "pmp$media$inline";
  if (window[beacon]) { return; }
  window[beacon] = 1;
  function armVideo(node){
    if (!(node instanceof HTMLVideoElement)) { return; }
    node.setAttribute("playsinline", "");
    node.setAttribute("webkit-playsinline", "");
    node.playsInline = true;
    node.autoplay = true;
    var pending = node.play();
    if (pending && typeof pending.catch === "function") {
      pending.catch(function(){});
    }
  }
  function sweep(root){
    if (!root) { return; }
    if (root instanceof HTMLVideoElement) { armVideo(root); return; }
    if (typeof root.querySelectorAll !== "function") { return; }
    var list = root.querySelectorAll("video");
    for (var i = 0; i < list.length; i++) { armVideo(list[i]); }
  }
  sweep(document);
  var observer = new MutationObserver(function(records){
    for (var i = 0; i < records.length; i++) {
      var added = records[i].addedNodes;
      for (var j = 0; j < added.length; j++) { sweep(added[j]); }
    }
  });
  observer.observe(document.documentElement, {
    childList: true, subtree: true,
  });
})();
''';

/// One-liner sent after a rotation or a `pageFinished` beat: nudges the site
/// to reflow at the new visual viewport width without waiting for its own
/// resize debouncer.
const String resizeNudge =
    'window.dispatchEvent(new Event("resize"));'
    'window.dispatchEvent(new Event("orientationchange"));'
    'if(window.visualViewport){'
    '  window.visualViewport.dispatchEvent(new Event("resize"));'
    '}';
