import QtQuick
import qs.Commons
import qs.services

// Estado da rede. Clique abre o painel.
BarItem {
  icon: Network.icon
  iconColor: Network.connected ? Theme.foreground : Theme.urgent
}
