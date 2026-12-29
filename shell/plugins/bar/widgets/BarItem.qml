import QtQuick
import qs.Commons
import qs.Ui

// Item clicável da barra: ícone + texto opcional, realce ao passar o mouse.
Rectangle {
  id: root
  property string icon: ""
  property string text: ""
  property color iconColor: Theme.foreground
  property color textColor: Theme.foreground
  property bool active: false
  signal clicked(var mouse)
  signal wheel(int delta)

  implicitHeight: Style.barHeight - 6
  implicitWidth: row.implicitWidth + Style.spacing * 2
  radius: Style.radiusSmall
  color: area.containsMouse || active ? Theme.hover : "transparent"
  Behavior on color { ColorAnimation { duration: Style.animFast } }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.spacingSmall
    Icon { glyph: root.icon; visible: root.icon !== ""; color: root.iconColor; size: Style.fontLarge; anchors.verticalCenter: parent.verticalCenter }
    Label { text: root.text; visible: root.text !== ""; color: root.textColor; anchors.verticalCenter: parent.verticalCenter }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(m) { root.clicked(m) }
    onWheel: function(w) { root.wheel(w.angleDelta.y > 0 ? 1 : -1) }
  }
}
