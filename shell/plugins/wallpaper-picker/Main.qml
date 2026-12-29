// Seletor de wallpaper. Abrir: hsapporo wallpaper pick (ou hsapporo shell wallpaper pick).
// Clique: todos os monitores · Shift+clique: só o monitor com foco · Esc fecha.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons
import qs.Ui
import qs.services

Scope {
  id: root
  property var items: []
  property string filter: ""
  property string listMode: Wallpaper.mode
  readonly property var shown: items.filter(i => !filter || i.title.toLowerCase().indexOf(filter.toLowerCase()) >= 0)

  function load() { lister.command = [Paths.bin, "wallpaper", "list", "--json", "--mode", listMode]; lister.running = true }
  onListModeChanged: if (panel.open) load()

  Process {
    id: lister
    stdout: StdioCollector { onStreamFinished: { try { root.items = JSON.parse(text) } catch (e) { root.items = [] } } }
  }

  OverlayPanel {
    id: panel
    namespace: "hokkaido_sapporo-wallpaper-picker"
    panelWidth: 980
    panelHeight: 640

    Column {
      anchors.fill: parent
      spacing: Style.spacing

      Row {
        width: parent.width
        spacing: Style.spacing
        Label { text: "Wallpaper"; font.bold: true; font.pixelSize: Style.fontLarge; anchors.verticalCenter: parent.verticalCenter }
        Button { text: "Wallpaper Engine"; primary: root.listMode === "engine"; onClicked: root.listMode = "engine" }
        Button { text: "Imagens"; primary: root.listMode === "shell"; onClicked: root.listMode = "shell" }
        TextField {
          id: search
          width: 280
          placeholder: "Buscar…"
          onTextChanged: root.filter = text
          input.Keys.onEscapePressed: panel.close()
        }
        Label {
          anchors.verticalCenter: parent.verticalCenter
          text: Wallpaper.mode === root.listMode ? "modo atual" : "escolher troca o modo para " + (root.listMode === "engine" ? "engine" : "shell")
          dim: true
          font.pixelSize: Style.fontSmall
        }
      }

      Label {
        visible: root.shown.length === 0
        text: root.listMode === "shell" ? "Nenhuma imagem em " + Wallpaper.shellDir : "Nenhum wallpaper encontrado."
        dim: true
      }

      GridView {
        id: grid
        width: parent.width
        height: parent.height - Style.controlHeight - Style.spacing * 2 - hint.height
        clip: true
        cellWidth: Math.floor(width / 5)
        cellHeight: cellWidth * 0.68
        model: root.shown
        delegate: Item {
          required property var modelData
          width: grid.cellWidth
          height: grid.cellHeight
          readonly property bool current: root.listMode === "engine" ? modelData.id === Wallpaper.engineId : modelData.path === Wallpaper.shellImage
          Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: Style.radiusSmall
            color: Theme.darkBackground
            border.width: parent.current ? 3 : area.containsMouse ? 2 : 0
            border.color: parent.current ? Theme.accent : Theme.foreground
            clip: true
            Image {
              anchors.fill: parent
              anchors.margins: 3
              source: parent.parent.modelData.preview ? "file://" + parent.parent.modelData.preview : ""
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              sourceSize.width: 360
            }
            Rectangle {
              anchors.bottom: parent.bottom; width: parent.width; height: Style.controlHeight * 0.8
              color: Util.alpha(Theme.darkerBackground, 0.75)
              Label { anchors.fill: parent; anchors.margins: 4; text: parent.parent.parent.modelData.title; font.pixelSize: Style.fontSmall }
            }
            MouseArea {
              id: area
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: function(m) {
                var it = parent.parent.modelData
                var mon = (m.modifiers & Qt.ShiftModifier) && Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
                Wallpaper.set(it.id, mon)
                if (Wallpaper.mode !== root.listMode) Wallpaper.setMode(root.listMode)
              }
            }
          }
        }
      }
      Label { id: hint; text: "clique: todos os monitores · Shift+clique: só o monitor com foco · Esc fecha"; dim: true; font.pixelSize: Style.fontSmall }
    }
  }

  ShellIpc {
    target: "wallpaper"
    function pick(): string { root.listMode = Wallpaper.mode; root.load(); panel.open = true; search.text = ""; return "aberto" }
    function close(): string { panel.close(); return "fechado" }
    function reload(): string { Wallpaper.reload(); return Wallpaper.mode }
  }
}
