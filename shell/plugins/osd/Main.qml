// Indicador de volume/brilho no rodapé do monitor com foco. Aparece quando o valor
// muda (teclas de mídia, roda do mouse na barra, outro programa) e some em 1,5 s.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import qs.Ui
import qs.services

Scope {
  id: root
  property bool shown: false
  property string icon: ""
  property real value: 0
  property string label: ""
  property bool ready: false

  function show(icon, value, label) {
    if (!ready) return
    root.icon = icon; root.value = value; root.label = label
    shown = true
    hide.restart()
  }

  Timer { id: hide; interval: 1500; onTriggered: root.shown = false }
  // não mostrar com os valores iniciais
  Timer { interval: 2500; running: true; onTriggered: root.ready = true }

  Connections {
    target: Audio
    function onVolumeChanged() { root.show(Audio.icon(Audio.volume, Audio.muted), Audio.volume, Math.round(Audio.volume * 100) + "%") }
    function onMutedChanged() { root.show(Audio.icon(Audio.volume, Audio.muted), Audio.muted ? 0 : Audio.volume, Audio.muted ? "mudo" : Math.round(Audio.volume * 100) + "%") }
    function onMicMutedChanged() { root.show(Audio.micMuted ? "󰍭" : "󰍬", Audio.micMuted ? 0 : Audio.micVolume, Audio.micMuted ? "microfone mudo" : "microfone ligado") }
  }
  Connections {
    target: Brightness
    function onRevisionChanged() {
      var m = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
      if (!Brightness.has(m) || Brightness.detecting) return
      root.show("󰃟", Brightness.value(m), Math.round(Brightness.value(m) * 100) + "%")
    }
  }

  PanelWindow {
    screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name) || Quickshell.screens[0]
    visible: root.shown
    anchors.bottom: true
    margins.bottom: 80
    implicitWidth: 300
    implicitHeight: Style.controlHeight * 1.6
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "hokkaido_sapporo-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    // não captura cliques
    mask: Region {}

    Card {
      anchors.fill: parent
      radius: height / 2
      Row {
        anchors.fill: parent
        anchors.leftMargin: Style.padding
        anchors.rightMargin: Style.padding
        spacing: Style.spacing
        Icon { glyph: root.icon; size: Style.fontHuge * 0.8; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter; width: Style.fontHuge }
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - Style.fontHuge - 70 - Style.spacing * 2
          height: 6; radius: 3; color: Theme.surfaceAlt
          Rectangle { width: parent.width * Math.min(1, root.value); height: parent.height; radius: 3; color: Theme.accent
            Behavior on width { NumberAnimation { duration: Style.animFast } } }
        }
        Label { text: root.label; width: 70; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideNone; fontSizeMode: Text.HorizontalFit }
      }
    }
  }
}
