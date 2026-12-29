import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

// Workspaces do monitor desta barra (split-monitor-workspaces: cada monitor tem
// os seus, numerados 1..N localmente). Clique troca; roda do mouse percorre.
Item {
  id: root
  property var screen
  implicitWidth: row.implicitWidth
  implicitHeight: Style.barHeight

  readonly property var list: Hyprland.workspaces.values
    .filter(w => w.id > 0 && w.monitor && screen && w.monitor.name === screen.name)
    .sort((a, b) => a.id - b.id)

  function cycle(dir) {
    var i = list.findIndex(w => w.active)
    var next = list[(i + dir + list.length) % list.length]
    if (next) next.activate()
  }

  // roda em qualquer lugar da faixa de workspaces
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: function(w) { root.cycle(w.angleDelta.y > 0 ? -1 : 1) }
  }

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    spacing: 4
  Repeater {
    model: root.list
    delegate: Rectangle {
      id: dot
      required property var modelData
      required property int index
      readonly property bool occupied: modelData.toplevels.values.length > 0
      readonly property bool current: modelData.active
      anchors.verticalCenter: parent.verticalCenter
      height: Style.barHeight - 10
      width: current ? height * 1.8 : height
      radius: height / 2
      color: current ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
      border.width: current ? 0 : 1
      border.color: modelData.urgent ? Theme.urgent : occupied ? Util.alpha(Theme.foreground, 0.5) : Util.alpha(Theme.foreground, 0.15)
      Behavior on width { NumberAnimation { duration: Style.animNormal; easing.type: Easing.OutCubic } }
      Behavior on color { ColorAnimation { duration: Style.animFast } }

      // centraliza pelo desenho do algarismo, não pela caixa da linha (que inclui o espaço
      // abaixo da linha de base e deixa o número "subido")
      FontMetrics { id: fm; font: num.font }
      Label {
        id: num
        anchors.centerIn: parent
        anchors.verticalCenterOffset: Math.round((fm.descent - fm.ascent + fm.tightBoundingRect("8").height) / 2)
        text: dot.index + 1
        font.pixelSize: Style.fontSmall
        font.bold: dot.current
        color: dot.current ? Theme.background : dot.occupied ? Theme.foreground : Theme.darkForeground
      }
      MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dot.modelData.activate() }
    }
  }

  }
}
