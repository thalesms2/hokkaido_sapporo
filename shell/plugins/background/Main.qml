// Wallpaper do modo shell: uma camada de fundo por monitor, com transição suave.
// No modo engine o linux-wallpaperengine desenha e este plugin não cria nada.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.services

Scope {
  Variants {
    model: Wallpaper.shellMode ? Quickshell.screens : []
    delegate: PanelWindow {
      id: win
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      color: Theme.darkerBackground
      WlrLayershell.namespace: "hokkaido_sapporo-background"
      WlrLayershell.layer: WlrLayer.Background

      readonly property string source: {
        var p = Wallpaper.imageFor(modelData.name)
        return p ? "file://" + p : ""
      }
      property bool flip: false
      onSourceChanged: { if (flip) a.source = source; else b.source = source; flip = !flip }
      Component.onCompleted: { a.source = source; flip = true }

      Image {
        id: a
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(win.width, win.height)
        opacity: win.flip ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
      }
      Image {
        id: b
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(win.width, win.height)
        opacity: win.flip ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
      }
    }
  }
}
