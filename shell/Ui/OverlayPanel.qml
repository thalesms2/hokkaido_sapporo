import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons

// Painel flutuante centralizado no monitor focado, com fundo escurecido.
// Esc ou clique fora fecha. Conteúdo vai como filhos (ficam dentro do Card).
//
//   OverlayPanel { id: p; namespace: "hokkaido_sapporo-x"; Label { text: "oi" } }
//   p.open = true
Scope {
  id: root
  property bool open: false
  property string namespace: "hokkaido_sapporo-panel"
  property real panelWidth: 520
  property real panelHeight: 360
  property bool keyboardFocus: true
  default property alias content: body.data
  signal closed()

  function close() { if (open) { open = false; closed() } }

  PanelWindow {
      visible: root.open
      screen: Quickshell.screens.find(s => s.name === (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")) || Quickshell.screens[0]
      anchors { top: true; bottom: true; left: true; right: true }
      color: Theme.scrim
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: root.namespace
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: root.keyboardFocus ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

      MouseArea { anchors.fill: parent; onClicked: root.close() }

      Card {
        anchors.centerIn: parent
        width: Math.min(root.panelWidth, parent.width - Style.spacingLarge * 2)
        height: Math.min(root.panelHeight, parent.height - Style.spacingLarge * 2)
        MouseArea { anchors.fill: parent }   // não fecha ao clicar dentro
        Item {
          id: body
          anchors.fill: parent
          anchors.margins: Style.padding
          focus: true
          Keys.onEscapePressed: root.close()
        }
      }
  }
}
