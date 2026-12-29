import QtQuick
import qs.Commons
import qs.services

// Atualizações pendentes (só aparece se houver). Clique abre o yay num terminal.
BarItem {
  visible: Updates.count > 0
  icon: "󰚰"
  text: String(Updates.count)
  iconColor: Theme.yellow
  onClicked: function(m) { if (m.button === Qt.RightButton) Updates.check(); else Updates.upgrade() }
}
