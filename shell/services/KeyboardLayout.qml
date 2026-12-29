pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Layout de teclado ativo (evento `activelayout` do Hyprland).
Singleton {
  id: root

  property string layout: ""
  // abreviação: "English (US, intl., with dead keys)" → "us-intl"
  readonly property string short: {
    var l = layout.toLowerCase()
    if (!l) return ""
    if (l.indexOf("portuguese (brazil") === 0) return "br"
    if (l.indexOf("english (us") === 0) return l.indexOf("intl") >= 0 ? "us-intl" : "us"
    return l.slice(0, 2)
  }

  function next() { Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]) }

  property Process init: Process {
    running: true
    command: ["hyprctl", "devices", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var kb = JSON.parse(text).keyboards || []
          var main = kb.find(k => k.main) || kb[0]
          if (main) root.layout = main.active_keymap
        } catch (e) {}
      }
    }
  }

  property Connections events: Connections {
    target: Hyprland
    function onRawEvent(ev) {
      if (ev.name !== "activelayout") return
      var d = String(ev.data); root.layout = d.slice(d.indexOf(",") + 1)
    }
  }
}
