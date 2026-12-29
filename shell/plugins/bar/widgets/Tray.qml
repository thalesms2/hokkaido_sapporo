import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.Commons

// Ícones da bandeja (StatusNotifier). Esquerdo: ativa (ou menu); direito: menu; meio: ação secundária.
Row {
  id: root
  property var barWindow
  spacing: 2

  Repeater {
    model: SystemTray.items.values
    delegate: Rectangle {
      id: cell
      required property var modelData
      width: Style.barHeight - 6
      height: width
      anchors.verticalCenter: parent.verticalCenter
      radius: Style.radiusSmall
      color: area.containsMouse ? Theme.hover : "transparent"

      IconImage {
        anchors.centerIn: parent
        implicitSize: Math.round(Style.fontLarge * 1.2)
        source: {
          var s = String(cell.modelData.icon)
          // ícone com caminho próprio: image://icon/nome?path=/dir
          if (s.indexOf("?path=") >= 0) {
            var name = s.slice(0, s.indexOf("?path=")).replace("image://icon/", "")
            var dir = s.slice(s.indexOf("?path=") + 6)
            return "file://" + dir + "/" + name.split("/").pop()
          }
          return s
        }
      }

      MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(m) {
          var item = cell.modelData
          var p = cell.mapToItem(null, 0, cell.height + 4)
          if (m.button === Qt.MiddleButton) item.secondaryActivate()
          else if (m.button === Qt.RightButton || item.onlyMenu) { if (item.hasMenu) item.display(root.barWindow, p.x, p.y) }
          else item.activate()
        }
        onWheel: function(w) { cell.modelData.scroll(w.angleDelta.y, false) }
      }
    }
  }
}
