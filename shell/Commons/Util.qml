pragma Singleton
import QtQuick
import Quickshell

Singleton {
  function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

  // cor com transparência (a: 0..1)
  function alpha(c, a) {
    var q = Qt.color(c)
    return Qt.rgba(q.r, q.g, q.b, clamp(Number(a), 0, 1))
  }

  // mistura a→b (t: 0..1)
  function mix(a, b, t) {
    var x = Qt.color(a), y = Qt.color(b)
    t = clamp(Number(t), 0, 1)
    return Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t, x.a + (y.a - x.a) * t)
  }

  function luminance(c) {
    var q = Qt.color(c)
    return 0.2126 * q.r + 0.7152 * q.g + 0.0722 * q.b
  }

  // texto legível sobre um fundo
  function contrastOn(bg, light, dark) { return luminance(bg) > 0.55 ? dark : light }

  // argumento seguro para sh -c
  function shellQuote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
}
