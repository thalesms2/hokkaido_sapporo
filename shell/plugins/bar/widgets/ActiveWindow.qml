import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

// Título da janela ativa — só na barra do monitor com foco.
Label {
  property var screen
  property real maxWidth: 400
  readonly property var win: Hyprland.activeToplevel
  // a janela ativa está sempre no monitor com foco
  readonly property bool here: !!(win && screen && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === screen.name)
  anchors.verticalCenter: parent ? parent.verticalCenter : undefined
  text: here && win.title ? win.title : ""
  visible: text !== ""
  width: Math.min(implicitWidth, maxWidth)
  dim: true
}
