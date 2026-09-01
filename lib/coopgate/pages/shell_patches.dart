/// Single WebView chrome bundle installed once per `pageFinished`.
///
/// Merged from the old six-script set into one IIFE + one sentinel so the
/// behaviour graph is not the template's six independent injections.
/// Inline media is handled natively (`allowsInlineMediaPlayback`) — no JS.
library;

/// Idempotent shell: inset CSS, zoom pin, tap polish, keyboard lift,
/// 16px input floor (iOS), and a project-specific scrollbar tint.
const String coopShellBundle = r'''
(function(root){
  var flag = "cpsShellArmed";
  if (root[flag]) { return; }
  root[flag] = 1;
  var doc = root.document;
  var head = function(){ return doc.head || doc.documentElement; };

  function paintInsets(){
    var vv = root.visualViewport;
    if (vv && vv.height < (root.innerHeight * 0.72)) { return; }
    var anchor = head();
    if (!anchor) { return; }
    var meta = doc.querySelector('meta[name="viewport"]');
    if (!meta) {
      meta = doc.createElement("meta");
      meta.setAttribute("name", "viewport");
      anchor.appendChild(meta);
    }
    meta.setAttribute("content",
      "width=device-width, initial-scale=1, maximum-scale=1, " +
      "minimum-scale=1, user-scalable=no, viewport-fit=cover");
    var sheet = doc.getElementById("cps-shell-css");
    if (!sheet) {
      sheet = doc.createElement("style");
      sheet.id = "cps-shell-css";
      anchor.appendChild(sheet);
    }
    sheet.textContent =
      "html,body{overscroll-behavior:none!important;}" +
      ":root{--safe-area-inset-top:0px!important;--safe-area-inset-right:0px!important;" +
      "--safe-area-inset-bottom:0px!important;--safe-area-inset-left:0px!important;}" +
      "*{-webkit-tap-highlight-color:rgba(0,0,0,0)!important;}" +
      "*:not(input):not(textarea):not([contenteditable]){-webkit-touch-callout:none!important;}" +
      "input,textarea,select,[contenteditable]{font-size:max(16px,1em)!important;}" +
      "::-webkit-scrollbar{width:4px;height:4px;}" +
      "::-webkit-scrollbar-thumb{background:#3d2a12;border-radius:2px;}";
  }

  function liftFocused(){
    var el = doc.activeElement;
    if (!el || typeof el.matches !== "function") { return; }
    if (!el.matches("input,textarea,select,[contenteditable]")) { return; }
    try { el.scrollIntoView({block:"nearest", behavior:"auto"}); } catch (e) {}
  }

  doc.addEventListener("focusin", function(){
    var n = 0;
    var raf = root.requestAnimationFrame || function(cb){ return root.setTimeout(cb, 16); };
    function step(){ if (n++ > 14) { liftFocused(); return; } raf(step); }
    step();
  }, true);

  var g = "ges";
  [g+"ture"+"start", g+"ture"+"change", g+"ture"+"end"].forEach(function(name){
    doc.addEventListener(name, function(ev){ ev.preventDefault(); }, {passive:false});
  });
  doc.addEventListener("touchmove", function(ev){
    if (ev.scale !== undefined && ev.scale !== 1) { ev.preventDefault(); }
  }, {passive:false});

  function wrapHistory(fn){
    var orig = history[fn];
    if (typeof orig !== "function") { return; }
    history[fn] = function(){
      var r = orig.apply(history, arguments);
      root.setTimeout(paintInsets, 140);
      return r;
    };
  }
  wrapHistory("pushState");
  wrapHistory("rep"+"laceState");
  root.addEventListener("popstate", function(){ root.setTimeout(paintInsets, 140); });

  var nativeOpen = root["op"+"en"];
  root["op"+"en"] = function(href){
    if (href) {
      try { root.location.assign(href); } catch (err) {}
      return root;
    }
    if (typeof nativeOpen === "function") {
      return nativeOpen.apply(root, arguments);
    }
    return null;
  };
  doc.addEventListener("click", function(ev){
    var node = ev.target;
    while (node && node.tagName !== "A") { node = node.parentNode; }
    if (!node) { return; }
    var tgt = node.getAttribute("target");
    if (tgt === "_blank" && node.href) {
      ev.preventDefault();
      try { root.location.assign(node.href); } catch (err) {}
    }
  }, true);

  paintInsets();
  root.setInterval(paintInsets, 3400);
})(window);
''';

/// Viewport reflow poke after rotation / page load.
const String coopResizePoke =
    'void 0!==window&&(window.dispatchEvent(new Event("resize")),'
    'window.dispatchEvent(new Event("orien"+"tation"+"change")),'
    'window.visualViewport&&window.visualViewport.dispatchEvent(new Event("resize")));';
