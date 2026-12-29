import QtQuick
import qs.Commons

// Botão só com ícone (barra, cabeçalho de painel).
Rectangle {
  id: root
  property string icon: ""
  property real size: Style.controlHeight
  property color iconColor: active ? Theme.accent : Theme.foreground
  property bool active: false
  property string tooltip: ""
  signal clicked(var mouse)

  implicitWidth: size
  implicitHeight: size
  radius: Style.radiusSmall
  color: area.pressed ? Theme.pressed : area.containsMouse ? Theme.hover : "transparent"
  Behavior on color { ColorAnimation { duration: Style.animFast } }

  Icon { anchors.centerIn: parent; glyph: root.icon; color: root.iconColor; size: root.size * 0.55 }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) { root.clicked(mouse) }
  }
}
