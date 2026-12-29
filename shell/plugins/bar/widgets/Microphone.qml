import QtQuick
import qs.Commons
import qs.services

// Microfone: clique liga/desliga o mudo; roda ajusta o volume de entrada.
BarItem {
  readonly property bool available: !!Audio.source && Audio.sources.length > 0
  icon: Audio.micMuted ? "󰍭" : "󰍬"
  iconColor: Audio.micMuted ? Theme.darkForeground : Theme.foreground
  onClicked: Audio.toggleMic()
  onWheel: d => Audio.setMicVolume(Audio.micVolume + d * 0.05)
}
