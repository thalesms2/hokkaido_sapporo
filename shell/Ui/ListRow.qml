import QtQuick
import qs.Commons

// Linha clicável de lista (dispositivo, conexão, ação). `selected` marca a atual.
Rectangle {
  id: root
  property string icon: ""
  property string text: ""
  property string detail: ""
  property bool selected: false
  signal clicked()

  implicitHeight: Style.controlHeight
  implicitWidth: 200
  radius: Style.radiusSmall
  color: area.containsMouse ? Theme.hover : selected ? Util.alpha(Theme.accent, 0.12) : "transparent"

  Row {
    anchors.fill: parent
    anchors.leftMargin: Style.spacing
    anchors.rightMargin: Style.spacing
    spacing: Style.spacing
    Icon { glyph: root.icon; visible: root.icon !== ""; size: Style.fontLarge; color: root.selected ? Theme.accent : Theme.foreground; anchors.verticalCenter: parent.verticalCenter; width: Style.fontLarge * 1.4 }
    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - (root.icon !== "" ? Style.fontLarge * 1.4 + Style.spacing : 0)
      Label { text: root.text; width: parent.width; color: root.selected ? Theme.accent : Theme.foreground }
      Label { text: root.detail; visible: root.detail !== ""; width: parent.width; dim: true; font.pixelSize: Style.fontSmall }
    }
  }
  MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
