import QtQuick
import Quickshell
import qs.Commons

// Data e hora (pt-BR). Clique abre o calendário.
BarItem {
  SystemClock { id: clock; precision: SystemClock.Minutes }
  text: Qt.locale("pt_BR").toString(clock.date, "ddd dd MMM  HH:mm")
  textColor: Theme.foreground
}
