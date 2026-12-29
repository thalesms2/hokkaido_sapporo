import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import qs.services

// Painel de áudio: volume de saída e entrada, escolha dos dispositivos.
BarPopup {
  id: root
  namespace: "hokkaido_sapporo-audio"
  panelWidth: 360

  Column {
    width: parent.width
    spacing: Style.spacingSmall

    SectionHeader { text: "SAÍDA" }
    Row {
      width: parent.width
      spacing: Style.spacing
      IconButton { icon: Audio.icon(Audio.volume, Audio.muted); active: !Audio.muted; onClicked: Audio.toggleMute() }
      Slider {
        width: parent.width - Style.controlHeight * 2 - Style.spacing * 2
        anchors.verticalCenter: parent.verticalCenter
        value: Audio.volume / Audio.maxVolume
        onMoved: v => Audio.setVolume(v * Audio.maxVolume)
      }
      Label { text: Math.round(Audio.volume * 100) + "%"; width: Style.controlHeight; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight }
    }
    Repeater {
      model: Audio.sinks
      ListRow {
        required property var modelData
        width: parent.width
        icon: "󰓃"
        text: Audio.label(modelData)
        selected: Audio.sink === modelData
        onClicked: Audio.setSink(modelData)
      }
    }

    Column {
      width: parent.width
      spacing: Style.spacingSmall
      visible: Audio.sources.length > 0
      Separator { width: parent.width }
      SectionHeader { text: "ENTRADA" }
      Row {
        width: parent.width
        spacing: Style.spacing
        IconButton { icon: Audio.micMuted ? "󰍭" : "󰍬"; active: !Audio.micMuted; onClicked: Audio.toggleMic() }
        Slider {
          width: parent.width - Style.controlHeight * 2 - Style.spacing * 2
          anchors.verticalCenter: parent.verticalCenter
          value: Audio.micVolume
          onMoved: v => Audio.setMicVolume(v)
        }
        Label { text: Math.round(Audio.micVolume * 100) + "%"; width: Style.controlHeight; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight }
      }
      Repeater {
        model: Audio.sources
        ListRow {
          required property var modelData
          width: parent.width
          icon: "󰍬"
          text: Audio.label(modelData)
          selected: Audio.source === modelData
          onClicked: Audio.setSource(modelData)
        }
      }
    }
    Separator { width: parent.width }
    Button { text: "Mixer (pavucontrol)"; icon: "󰕾"; width: parent.width; onClicked: { root.closeRequested(); Quickshell.execDetached(["pypr-client", "toggle", "volume"]) } }
  }
}
