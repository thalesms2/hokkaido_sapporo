pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel 2.15
import qs.Commons

// Toggles (hsapporo toggle): observa ~/.local/state/hokkaido_sapporo/toggles/ e
// expõe o estado. Mudar passa sempre pelo CLI, que aplica os efeitos.
Singleton {
  id: root

  readonly property string dir: Paths.state + "/toggles"
  property var flags: []          // nomes dos arquivos-flag presentes
  property bool nightlight: false // vem do systemd (não é flag)
  property bool dictation: false  // serviço voxtype

  // nome, ícone, descrição, padrão
  readonly property var all: [
    { name: "nightlight", icon: "󰖔", label: "Luz noturna", def: false },
    { name: "dnd", icon: "󰂛", label: "Não perturbe", def: false },
    { name: "stay-awake", icon: "󰅶", label: "Ficar acordado", def: false },
    { name: "bar", icon: "󰍜", label: "Barra", def: true },
    { name: "gaps", icon: "󰕰", label: "Espaço entre janelas", def: true },
    { name: "animations", icon: "󰄄", label: "Animações", def: true },
    { name: "transparency", icon: "󰂵", label: "Transparência", def: true },
    { name: "suspend", icon: "󰒲", label: "Suspender por inatividade", def: false },
    { name: "wallpaper-engine", icon: "󰸉", label: "Wallpaper Engine", def: true },
    { name: "dictation", icon: "󰍬", label: "Ditado por voz (usa VRAM)", def: false }
  ]

  function isOn(name) {
    if (name === "nightlight") return nightlight
    if (name === "dictation") return dictation
    if (name === "wallpaper-engine") return Wallpaper.mode === "engine"
    var t = all.find(x => x.name === name)
    if (!t) return false
    return t.def ? flags.indexOf(name + "-off") < 0 : flags.indexOf(name + "-on") >= 0
  }

  function set(name, on) { run([Paths.bin, "toggle", name, on ? "on" : "off"]) }
  function toggle(name) { run([Paths.bin, "toggle", name, "toggle"]) }
  function run(cmd) { runner.command = cmd; runner.running = true }

  property Process runner: Process { onExited: root.checkNightlight() }

  property FolderListModel model: FolderListModel {
    folder: "file://" + root.dir
    showDirs: false
    showHidden: false
    onCountChanged: root.refresh()
    onStatusChanged: root.refresh()
  }
  function refresh() {
    var out = []
    for (var i = 0; i < model.count; i++) out.push(model.get(i, "fileName"))
    flags = out
  }

  function checkNightlight() { nl.running = true }
  property Process nl: Process {
    command: ["systemctl", "--user", "is-active", "hsapporo-nightlight.service", "voxtype.service"]
    stdout: StdioCollector {
      onStreamFinished: {
        var l = text.trim().split("\n")
        root.nightlight = l[0] === "active"
        root.dictation = l[1] === "active"
      }
    }
  }
  property Timer poll: Timer { interval: 15000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.checkNightlight() }

  Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root.dir])
}
