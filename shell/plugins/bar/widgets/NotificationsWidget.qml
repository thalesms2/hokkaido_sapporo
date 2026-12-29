import QtQuick
import qs.Commons
import qs.services

// Sino: quantidade de notificações no histórico; riscado com "não perturbe".
BarItem {
  visible: Notifications.enabled
  icon: Notifications.dnd ? "󰂛" : Notifications.count > 0 ? "󰂚" : "󰂜"
  text: Notifications.count > 0 ? String(Notifications.count) : ""
  iconColor: Notifications.dnd ? Theme.darkForeground : Notifications.count > 0 ? Theme.accent : Theme.foreground
}
