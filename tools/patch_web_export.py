#!/usr/bin/env python3
"""Post-export HTML5 patcher for Dragon Simulator v6.
- Ensures a single clean viewport-fit=cover meta tag & links manifest.json
- Generates exports/web/manifest.json (standalone, orientation: landscape)
- Injects Bulletproof Forced-Landscape Mode (CSS 90deg CW rotation + native resolution resize + exact touch/pointer coordinate remapping)
  so landscape works on iPhone Safari, in-app browsers, and with Portrait Orientation Lock enabled!
"""
import json
import os
import re

WEB_DIR = "/workspace/dragon-simulator/exports/web"
INDEX_PATH = os.path.join(WEB_DIR, "index.html")
MANIFEST_PATH = os.path.join(WEB_DIR, "manifest.json")

MANIFEST = {
    "name": "Dragon Simulator",
    "short_name": "Dragon Sim",
    "description": "3D dragon flight and city destruction game over London, New York, Tokyo, Dubai and Reykjavik with dynamic weather and retro stage passwords.",
    "start_url": "./index.html",
    "display": "standalone",
    "orientation": "landscape",
    "background_color": "#0a0c14",
    "theme_color": "#0a0c14",
    "icons": [
        {"src": "index.icon.png", "sizes": "144x144", "type": "image/png"},
        {"src": "index.apple-touch-icon.png", "sizes": "180x180", "type": "image/png"}
    ]
}

INJECT_HEAD = """<!-- DRAGON_V6_LANDSCAPE_START -->
<link rel="manifest" href="manifest.json">
<meta name="theme-color" content="#0a0c14">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<meta name="mobile-web-app-capable" content="yes">
<style id="dragon-v6-style">
* { box-sizing: border-box; }
html, body {
  margin: 0; padding: 0;
  width: 100vw; height: 100vh;
  width: 100dvw; height: 100dvh;
  overflow: hidden; position: fixed; inset: 0;
  touch-action: none !important; overscroll-behavior: none;
  user-select: none; -webkit-user-select: none; -webkit-touch-callout: none;
  background: #0a0c14;
}
#canvas {
  display: block;
  width: 100%; height: 100%;
  touch-action: none !important;
}
#dragon-stage {
  position: fixed;
  top: 0; left: 0;
  width: 100vw; height: 100vh;
  width: 100dvw; height: 100dvh;
  overflow: hidden;
  background: #0a0c14;
}
body.forced-landscape #dragon-stage {
  position: fixed !important;
  top: 0 !important;
  left: 0 !important;
  width: var(--fl-w) !important;
  height: var(--fl-h) !important;
  transform: translate(var(--fl-h), 0px) rotate(90deg) !important;
  transform-origin: 0 0 !important;
}
body.forced-landscape #canvas {
  width: 100% !important;
  height: 100% !important;
}
#status { background: radial-gradient(circle at 50% 35%, #1d2233 0%, #090b12 100%) !important; }
</style>
<script id="dragon-v6-landscape">
(function() {
  var nativeInnerW = Object.getOwnPropertyDescriptor(window, 'innerWidth');
  var nativeInnerH = Object.getOwnPropertyDescriptor(window, 'innerHeight');
  var forced = false;
  var lastRealW = 0;
  var lastRealH = 0;

  function getRealSize() {
    var w = nativeInnerW && nativeInnerW.get ? nativeInnerW.get.call(window) : document.documentElement.clientWidth;
    var h = nativeInnerH && nativeInnerH.get ? nativeInnerH.get.call(window) : document.documentElement.clientHeight;
    return { w: Math.max(1, Math.round(w)), h: Math.max(1, Math.round(h)) };
  }

  // Override innerWidth/innerHeight so Godot's canvas_resize_policy=2 renders a true native (vh x vw) landscape buffer!
  try {
    Object.defineProperty(window, 'innerWidth', {
      configurable: true,
      get: function() {
        var r = getRealSize();
        return (forced && r.h > r.w) ? r.h : r.w;
      }
    });
    Object.defineProperty(window, 'innerHeight', {
      configurable: true,
      get: function() {
        var r = getRealSize();
        return (forced && r.h > r.w) ? r.w : r.h;
      }
    });
  } catch (e) {}

  function patchCanvasRect(canvas) {
    if (!canvas || canvas.__dragonRectPatched) return;
    canvas.__dragonRectPatched = true;
    var origRect = canvas.getBoundingClientRect.bind(canvas);
    canvas.getBoundingClientRect = function() {
      var r = getRealSize();
      if (forced && r.h > r.w) {
        return new DOMRect(0, 0, r.h, r.w);
      }
      return origRect();
    };
  }

  function applyLayout(dispatchResize) {
    var r = getRealSize();
    // Auto-disengage forced rotation when phone is naturally rotated to landscape!
    if (forced && r.w > r.h) {
      forced = false;
    }
    var canvas = document.getElementById('canvas');
    patchCanvasRect(canvas);
    if (forced && r.h > r.w) {
      document.documentElement.style.setProperty('--fl-w', r.h + 'px');
      document.documentElement.style.setProperty('--fl-h', r.w + 'px');
      document.body.classList.add('forced-landscape');
      var stage = document.getElementById('dragon-stage');
      if (stage) {
        stage.style.setProperty('width', r.h + 'px', 'important');
        stage.style.setProperty('height', r.w + 'px', 'important');
        stage.style.setProperty('transform', 'translate(' + r.w + 'px, 0px) rotate(90deg)', 'important');
        stage.style.setProperty('transform-origin', '0 0', 'important');
      }
    } else {
      document.body.classList.remove('forced-landscape');
      var stage2 = document.getElementById('dragon-stage');
      if (stage2) {
        stage2.style.removeProperty('width');
        stage2.style.removeProperty('height');
        stage2.style.removeProperty('transform');
        stage2.style.removeProperty('transform-origin');
      }
    }
    lastRealW = r.w;
    lastRealH = r.h;
    if (dispatchResize) {
      window.scrollTo(0, 0);
      window.dispatchEvent(new Event('resize'));
      requestAnimationFrame(function() {
        var rNow = getRealSize();
        var sNow = document.getElementById('dragon-stage');
        if (forced && rNow.h > rNow.w && sNow) {
          sNow.style.setProperty('width', rNow.h + 'px', 'important');
          sNow.style.setProperty('height', rNow.w + 'px', 'important');
          sNow.style.setProperty('transform', 'translate(' + rNow.w + 'px, 0px) rotate(90deg)', 'important');
        }
      });
    }
  }

  function mapPoint(clientX, clientY) {
    var r = getRealSize();
    // Inverse of CSS translate(vw, 0) rotate(90deg) around (0,0):
    // forward: sx = vw - cy, sy = cx  =>  inverse: cx = sy, cy = vw - sx
    return { x: clientY, y: r.w - clientX };
  }

  function remapPointerOrMouse(e) {
    if (!forced || e.__dragonMapped) return;
    var r = getRealSize();
    if (r.w >= r.h) return;
    var canvas = document.getElementById('canvas');
    if (!canvas) return;
    e.stopImmediatePropagation();
    e.preventDefault();
    var m = mapPoint(e.clientX, e.clientY);
    var Ctor = (typeof PointerEvent !== 'undefined' && e instanceof PointerEvent) ? PointerEvent : MouseEvent;
    var init = {
      bubbles: true, cancelable: true, composed: true, view: window,
      clientX: m.x, clientY: m.y, screenX: m.x, screenY: m.y,
      button: e.button, buttons: e.buttons,
      ctrlKey: e.ctrlKey, shiftKey: e.shiftKey, altKey: e.altKey, metaKey: e.metaKey
    };
    if (Ctor === PointerEvent) {
      init.pointerId = e.pointerId;
      init.pointerType = e.pointerType;
      init.isPrimary = e.isPrimary;
      init.width = e.width;
      init.height = e.height;
      init.pressure = e.pressure;
    }
    var syn = new Ctor(e.type, init);
    syn.__dragonMapped = true;
    canvas.dispatchEvent(syn);
  }

  function remapTouch(e) {
    if (!forced || e.__dragonMapped) return;
    var r = getRealSize();
    if (r.w >= r.h) return;
    var canvas = document.getElementById('canvas');
    if (!canvas || typeof Touch === 'undefined') return;
    e.stopImmediatePropagation();
    e.preventDefault();
    function mapList(list) {
      var out = [];
      for (var i = 0; i < list.length; i++) {
        var t = list[i];
        var m = mapPoint(t.clientX, t.clientY);
        out.push(new Touch({
          identifier: t.identifier, target: canvas,
          clientX: m.x, clientY: m.y, pageX: m.x, pageY: m.y, screenX: m.x, screenY: m.y,
          radiusX: t.radiusX || 1, radiusY: t.radiusY || 1, rotationAngle: t.rotationAngle || 0, force: t.force || 1
        }));
      }
      return out;
    }
    try {
      var syn = new TouchEvent(e.type, {
        bubbles: true, cancelable: true, composed: true,
        touches: mapList(e.touches),
        targetTouches: mapList(e.targetTouches),
        changedTouches: mapList(e.changedTouches)
      });
      syn.__dragonMapped = true;
      canvas.dispatchEvent(syn);
    } catch (err) {}
  }

  function attachInterceptors() {
    var canvas = document.getElementById('canvas');
    if (!canvas || canvas.__dragonEventsAttached) return;
    canvas.__dragonEventsAttached = true;
    patchCanvasRect(canvas);
    ['pointerdown', 'pointermove', 'pointerup', 'pointercancel', 'mousedown', 'mousemove', 'mouseup'].forEach(function(ev) {
      canvas.addEventListener(ev, remapPointerOrMouse, { capture: true, passive: false });
    });
    ['touchstart', 'touchmove', 'touchend', 'touchcancel'].forEach(function(ev) {
      canvas.addEventListener(ev, remapTouch, { capture: true, passive: false });
    });
  }

  window.dragonIsForcedLandscape = function() { return forced; };

  window.dragonSetForcedLandscape = function(on) {
    forced = !!on;
    attachInterceptors();
    applyLayout(true);
    setTimeout(function() { applyLayout(true); }, 80);
    return forced ? 'forced' : 'normal';
  };

  window.dragonToggleForcedLandscape = function() {
    attachInterceptors();
    var r = getRealSize();
    if (forced) {
      return window.dragonSetForcedLandscape(false);
    }
    // Try native fullscreen + orientation lock first when supported
    var el = document.documentElement;
    if (!document.fullscreenElement && (el.requestFullscreen || el.webkitRequestFullscreen)) {
      try {
        var req = el.requestFullscreen || el.webkitRequestFullscreen;
        var p = req.call(el);
        if (p && p.then) {
          p.then(function() {
            if (screen.orientation && screen.orientation.lock) {
              screen.orientation.lock('landscape').catch(function() {});
            }
          }).catch(function() {});
        }
      } catch (e) {}
    }
    // If portrait, immediately engage CSS Forced Landscape if native lock doesn't flip within 240ms
    if (r.h > r.w) {
      setTimeout(function() {
        var r2 = getRealSize();
        if (r2.h > r2.w && !forced) {
          window.dragonSetForcedLandscape(true);
        }
      }, 240);
      return 'forced';
    }
    return 'native';
  };

  function guardedReflow() {
    var r = getRealSize();
    if (Math.abs(r.w - lastRealW) > 1 || Math.abs(r.h - lastRealH) > 1) {
      applyLayout(true);
    }
  }

  window.addEventListener('DOMContentLoaded', function() {
    attachInterceptors();
    applyLayout(false);
  });
  window.addEventListener('orientationchange', function() {
    setTimeout(guardedReflow, 120);
    setTimeout(guardedReflow, 360);
  });
  if (window.visualViewport) {
    window.visualViewport.addEventListener('resize', function() {
      setTimeout(guardedReflow, 80);
    });
  }
})();
</script>
<!-- DRAGON_V6_LANDSCAPE_END -->"""

def main():
    with open(MANIFEST_PATH, "w", encoding="utf-8") as f:
        json.dump(MANIFEST, f, indent=2)

    with open(INDEX_PATH, "r", encoding="utf-8") as f:
        html = f.read()

    # Remove any previous injected block
    html = re.sub(r"<!-- DRAGON_V6_LANDSCAPE_START -->[\s\S]*?<!-- DRAGON_V6_LANDSCAPE_END -->\s*", "", html)

    # Replace ALL <meta name="viewport" ...> tags with a single clean viewport-fit=cover tag
    html = re.sub(r'<meta\s+name="viewport"[^>]*>\s*', '', html)
    html = html.replace(
        '<meta charset="utf-8">',
        '<meta charset="utf-8">\n\t\t<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover">'
    )

    # Deduplicate <title> if ever duplicated
    titles = re.findall(r'<title>.*?</title>', html)
    if len(titles) > 1:
        first = True
        def keep_first(match):
            nonlocal first
            if first:
                first = False
                return match.group(0)
            return ""
        html = re.sub(r'<title>.*?</title>\s*', keep_first, html)

    # Wrap <canvas id="canvas">...</canvas> inside <div id="dragon-stage"> if not already wrapped
    if 'id="dragon-stage"' not in html:
        html = re.sub(
            r'(<canvas\s+id="canvas"[\s\S]*?</canvas>)',
            r'<div id="dragon-stage">\1</div>',
            html,
            count=1,
        )

    # Inject manifest link + CSS + Bulletproof Landscape JS right before </head>
    html = html.replace("</head>", INJECT_HEAD + "\n\t</head>", 1)

    with open(INDEX_PATH, "w", encoding="utf-8") as f:
        f.write(html)

    # Quick sanity assertions
    assert html.count('name="viewport"') == 1, f"Expected 1 viewport meta, got {html.count('name="viewport"')}"
    assert html.count('<title>') == 1, f"Expected 1 title, got {html.count('<title>')}"
    assert 'href="manifest.json"' in html
    assert 'dragonToggleForcedLandscape' in html
    print("Patched exports/web/index.html and wrote exports/web/manifest.json cleanly!")

if __name__ == "__main__":
    main()
