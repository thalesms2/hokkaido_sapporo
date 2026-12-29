import QtQuick
import qs.Commons
import qs.Ui
import qs.services

// Indicadores de toggles fora do normal (luz noturna, ficar acordado, wallpaper do shell).
// Clique desfaz.
Row {
  spacing: 2
  Repeater {
    model: [
      { name: "nightlight", icon: "󰖔", show: Toggles.isOn("nightlight"), color: Theme.orange },
      { name: "stay-awake", icon: "󰅶", show: Toggles.isOn("stay-awake"), color: Theme.yellow },
      { name: "suspend", icon: "󰒲", show: Toggles.isOn("suspend"), color: Theme.darkForeground }
    ].filter(t => t.show)
    BarItem {
      required property var modelData
      icon: modelData.icon
      iconColor: modelData.color
      onClicked: Toggles.toggle(modelData.name)
    }
  }
}
