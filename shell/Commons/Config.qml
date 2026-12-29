pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Config do usuário para o shell: ~/.config/hokkaido_sapporo/shell.toml (opcional, relida ao vivo).
//
//   [plugins]
//   enabled = ["clipboard"]     # liga plugins que vêm desligados
//   disabled = ["demo"]         # desliga plugins que vêm ligados
//
//   [style]
//   font = "FiraCode Nerd Font"
//   font-size = 12
//   radius = 8
Singleton {
  id: root

  property var values: ({})
  property bool loaded: false

  function get(key, fallback) {
    var v = values[key]
    return v === undefined ? fallback : v
  }

  function list(key) {
    var v = values[key]
    return Array.isArray(v) ? v : []
  }

  // plugin ligado? `byDefault` vem do manifest do plugin
  function pluginEnabled(id, byDefault) {
    if (list("plugins.disabled").indexOf(id) >= 0) return false
    if (list("plugins.enabled").indexOf(id) >= 0) return true
    return !!byDefault
  }

  property FileView file: FileView {
    path: Paths.userShellConfig
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { root.values = Toml.parse(text()); root.loaded = true }
    onLoadFailed: { root.values = {}; root.loaded = true }
  }
}
