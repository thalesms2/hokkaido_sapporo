pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Atualizações pendentes: repositórios (checkupdates, do pacman-contrib — não mexe no
// banco do pacman) + AUR (yay -Qua). Verifica ao iniciar e a cada 2 horas.
Singleton {
  id: root
  property var repo: []
  property var aur: []
  readonly property int count: repo.length + aur.length
  property bool checking: repoProc.running || aurProc.running
  property double checkedAt: 0

  function check() {
    if (!repoProc.running) repoProc.running = true
    if (!aurProc.running) aurProc.running = true
  }
  function upgrade() {
    Quickshell.execDetached(["ghostty", "--title=Atualizar sistema", "-e", "sh", "-c", "yay -Syu; echo; read -p 'Enter para fechar' x"])
  }

  function lines(t) { return t.trim() ? t.trim().split("\n") : [] }

  property Process repoProc: Process {
    command: ["checkupdates"]
    stdout: StdioCollector { onStreamFinished: { root.repo = root.lines(text); root.checkedAt = Date.now() } }
  }
  property Process aurProc: Process {
    command: ["yay", "-Qua"]
    stdout: StdioCollector { onStreamFinished: root.aur = root.lines(text) }
  }
  property Timer poll: Timer { interval: 2 * 3600 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.check() }
}
