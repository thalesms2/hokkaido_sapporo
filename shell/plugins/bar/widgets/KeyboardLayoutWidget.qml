import QtQuick
import qs.Commons
import qs.services

// Layout do teclado. Clique alterna para o próximo.
BarItem {
  text: KeyboardLayout.short
  visible: text !== ""
  textColor: Theme.darkForeground
  onClicked: KeyboardLayout.next()
}
