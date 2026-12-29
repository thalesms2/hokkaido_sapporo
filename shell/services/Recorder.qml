pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons

// Gravação de tela com gpu-screen-recorder (monitor com foco, 60 fps, áudio da saída padrão).
// Arquivos em ~/Vídeos/Gravações (ou $XDG_VIDEOS_DIR/Gravações).
Singleton {
  id: root

  readonly property bool recording: proc.running
  property string file: ""
  property double startedAt: 0
  property string lastFile: ""

  readonly property string dir: (Quickshell.env("XDG_VIDEOS_DIR") || (Paths.home + "/Vídeos")) + "/Gravações"

  function start(withAudio) {
    if (recording) return
    var mon = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "screen"
    var stamp = Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
    file = dir + "/gravação_" + stamp + ".mp4"
    var cmd = ["sh", "-c", "mkdir -p \"$1\" && shift && exec \"$@\"", "sh", dir,
               "gpu-screen-recorder", "-w", mon, "-f", "60", "-k", "auto", "-o", file]
    if (withAudio !== false) cmd.splice(cmd.length - 2, 0, "-a", "default_output")
    proc.command = cmd
    startedAt = Date.now()
    proc.running = true
  }

  function stop() { if (recording) proc.signal(2) }   // SIGINT: finaliza o arquivo
  function toggle() { recording ? stop() : start(true) }

  property Process proc: Process {
    stderr: StdioCollector { id: err }
    onExited: function(code) {
      if (code === 0 || code === 130 || code === 2) {
        root.lastFile = root.file
        Quickshell.execDetached(["notify-send", "-a", "Gravação", "-i", "media-record", "Gravação salva", root.file])
      } else {
        Quickshell.execDetached(["notify-send", "-a", "Gravação", "-u", "critical", "Falha na gravação", err.text.slice(-300)])
      }
    }
  }

  // tempo decorrido (mm:ss), atualizado a cada segundo enquanto grava
  property string elapsed: "00:00"
  property Timer tick: Timer {
    interval: 1000; repeat: true; running: root.recording; triggeredOnStart: true
    onTriggered: {
      var s = Math.floor((Date.now() - root.startedAt) / 1000)
      root.elapsed = String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0")
    }
  }
}
