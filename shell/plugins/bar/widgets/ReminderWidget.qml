import QtQuick
import qs.Commons
import qs.services

// Próximo lembrete (só aparece se houver). Clique abre a lista.
BarItem {
  icon: "󰀠"
  text: Reminders.next ? Reminders.human(Reminders.left(Reminders.next)) : ""
  iconColor: Theme.magenta
}
