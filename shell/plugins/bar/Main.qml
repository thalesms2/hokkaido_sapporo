// Barra: uma por monitor. Config em [bar] no ~/.config/hokkaido_sapporo/shell.toml:
//   monitors = ["DP-1", "DP-2"]     # padrão: todos
//   hide = ["keyboard", "tray"]     # widgets escondidos
// IPC: hsapporo shell bar toggle <painel>   (audio, network, clock, power, monitors)
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.services

Scope {
  id: root

  property var bars: []

  Variants {
    // toggle "bar" desligado: sem barra
    model: {
      if (!Toggles.isOn("bar") || !Toggles.flags) return []
      var only = Config.list("bar.monitors")
      return Quickshell.screens.filter(s => only.length === 0 || only.indexOf(s.name) >= 0)
    }
    delegate: Bar {
      required property var modelData
      screen: modelData
      Component.onCompleted: root.bars = root.bars.concat([this])
      Component.onDestruction: root.bars = root.bars.filter(b => b !== this)
    }
  }

  function focusedBar() {
    var name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    return bars.find(b => b.screen && b.screen.name === name) || bars[0]
  }

  ShellIpc {
    target: "bar"
    function toggle(panel: string): string {
      var b = root.focusedBar()
      if (!b) return "sem barra"
      b.toggle(panel, -1)
      return b.openPanel || "fechado"
    }
    function close(): string { root.bars.forEach(b => b.openPanel = ""); return "fechado" }
  }
}
