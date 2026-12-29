pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Estado do wallpaper híbrido (~/.config/hokkaido_sapporo/wallpaper.toml, via
// `hsapporo wallpaper current --json`). Relido quando o arquivo muda.
Singleton {
  id: root

  property string mode: "engine"
  property string engineId: ""
  property string enginePreview: ""
  property var engineMonitors: ({})
  property string shellImage: ""
  property var shellMonitors: ({})
  property string shellDir: ""

  readonly property bool shellMode: mode === "shell"

  // imagem para o modo shell num monitor
  function imageFor(monitor) { return shellMonitors[monitor] || shellImage }
  // imagem que representa o wallpaper atual (lock, tema a partir da imagem)
  function displayImage(monitor) { return shellMode ? imageFor(monitor) : enginePreview }

  function reload() { if (!proc.running) proc.running = true }
  function set(id, monitor) {
    var cmd = [Paths.bin, "wallpaper", "set", id]
    if (monitor) cmd.push("--monitor", monitor)
    Quickshell.execDetached(cmd)
  }
  function setMode(m) { Quickshell.execDetached([Paths.bin, "wallpaper", "mode", m]) }

  property Process proc: Process {
    running: true
    command: [Paths.bin, "wallpaper", "current", "--json"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var c = JSON.parse(text)
          root.mode = c.mode
          root.engineId = c.engine.id
          root.enginePreview = c.engine.preview || ""
          root.engineMonitors = c.engine.monitors || {}
          root.shellImage = c.shell.image || ""
          root.shellMonitors = c.shell.monitors || {}
          root.shellDir = c.shell.dir || ""
        } catch (e) { console.warn("wallpaper: " + e) }
      }
    }
  }

  property FileView file: FileView {
    path: Paths.config + "/wallpaper.toml"
    watchChanges: true
    printErrors: false
    onFileChanged: root.reload()
  }
}
