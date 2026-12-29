import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons

// Painel que abre logo abaixo da barra, alinhado ao widget que o abriu.
// Ocupa a área livre do monitor (respeita a zona exclusiva da barra) só para
// capturar o clique fora, que fecha. Esc também fecha.
//
//   BarPopup { screen: bar.screen; open: …; anchorX: centro do widget; Column { … } }
PanelWindow {
  id: root
  property bool open: false
  property real anchorX: width / 2
  property real panelWidth: 340
  property real panelHeight: body.childrenRect.height + Style.padding * 2
  property string namespace: "hokkaido_sapporo-popup"
  default property alias content: body.data
  signal closeRequested()

  visible: open
  color: "transparent"
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Normal
  WlrLayershell.namespace: namespace
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  MouseArea { anchors.fill: parent; onClicked: root.closeRequested() }

  Card {
    id: card
    x: Util.clamp(root.anchorX - width / 2, Style.spacing, root.width - width - Style.spacing)
    y: Style.spacingSmall
    width: root.panelWidth
    height: root.panelHeight
    opacity: root.open ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.animFast } }

    MouseArea { anchors.fill: parent }   // clique dentro não fecha
    Item {
      id: body
      x: Style.padding
      y: Style.padding
      width: parent.width - Style.padding * 2
      height: childrenRect.height
      focus: true
      Keys.onEscapePressed: root.closeRequested()
    }
  }
}
