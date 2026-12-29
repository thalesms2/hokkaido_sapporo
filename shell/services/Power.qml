pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Perfis de energia (power-profiles-daemon) e ações de sessão.
Singleton {
  id: root

  property string profile: ""
  readonly property var profiles: ["performance", "balanced", "power-saver"]
  readonly property var profileNames: ({ "performance": "Desempenho", "balanced": "Equilibrado", "power-saver": "Economia" })
  readonly property var profileIcons: ({ "performance": "󰓅", "balanced": "󰾅", "power-saver": "󰾆" })

  function setProfile(p) { setProc.command = ["powerprofilesctl", "set", p]; setProc.running = true }

  property Process getProc: Process {
    running: true
    command: ["powerprofilesctl", "get"]
    stdout: StdioCollector { onStreamFinished: root.profile = text.trim() }
  }
  property Process setProc: Process { onExited: root.getProc.running = true }
  // muda por fora (outro programa) → reler de tempos em tempos
  property Timer poll: Timer { interval: 60000; running: true; repeat: true; onTriggered: root.getProc.running = true }

  // ações de sessão
  readonly property var actions: [
    { id: "lock", name: "Bloquear", icon: "󰌾", confirm: false },
    { id: "suspend", name: "Suspender", icon: "󰒲", confirm: false },
    { id: "logout", name: "Sair", icon: "󰍃", confirm: true },
    { id: "reboot", name: "Reiniciar", icon: "󰜉", confirm: true },
    { id: "poweroff", name: "Desligar", icon: "󰐥", confirm: true }
  ]

  function run(id) {
    var cmd = {
      "lock": [Paths.bin, "shell", "lock", "lock"],
      "suspend": ["systemctl", "suspend"],
      "logout": ["uwsm", "stop"],
      "reboot": ["systemctl", "reboot"],
      "poweroff": ["systemctl", "poweroff"]
    }[id]
    if (cmd) Quickshell.execDetached(cmd)
  }
}
