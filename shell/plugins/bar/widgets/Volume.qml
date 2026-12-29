import QtQuick
import qs.Commons
import qs.services

// Volume: clique abre o painel; meio = mudo; roda = ±5%.
BarItem {
  id: root
  icon: Audio.icon(Audio.volume, Audio.muted)
  text: Audio.ready ? Math.round(Audio.volume * 100) + "%" : ""
  iconColor: Audio.muted ? Theme.darkForeground : Theme.foreground
  onWheel: d => Audio.step(d * 0.05)
}
