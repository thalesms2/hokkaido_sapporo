pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel 2.15
import qs.Commons

// Lembretes pendentes (hsapporo reminder). Relê quando a pasta de estado muda.
Singleton {
  id: root
  readonly property string dir: Paths.state + "/reminders"
  property var items: []                 // [{ id, message, due }]
  readonly property int count: items.length
  property double now: Date.now()

  function left(item) { return Math.max(0, Math.round(item.due - now / 1000)) }
  function human(sec) {
    var h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60), s = sec % 60
    if (h) return h + "h" + String(m).padStart(2, "0")
    if (m) return m + ":" + String(s).padStart(2, "0")
    return s + " s"
  }
  readonly property var next: items.length ? items[0] : null

  function create(duration, message) { Quickshell.execDetached([Paths.bin, "reminder", duration, message]) }
  function cancel(id) { Quickshell.execDetached([Paths.bin, "reminder", "cancel", id]) }
  function clear() { Quickshell.execDetached([Paths.bin, "reminder", "clear"]) }
  function reload() { if (!proc.running) proc.running = true }

  property Process proc: Process {
    command: [Paths.bin, "reminder", "list", "--json"]
    stdout: StdioCollector { onStreamFinished: { try { root.items = JSON.parse(text) } catch (e) { root.items = [] } } }
  }
  property FolderListModel model: FolderListModel {
    folder: "file://" + root.dir
    nameFilters: ["*.json"]
    showDirs: false
    onCountChanged: root.reload()
  }
  property Timer tick: Timer { interval: 1000; repeat: true; running: root.count > 0; onTriggered: root.now = Date.now() }
  Component.onCompleted: { Quickshell.execDetached(["mkdir", "-p", root.dir]); reload() }
}
