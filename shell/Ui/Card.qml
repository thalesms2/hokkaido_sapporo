import QtQuick
import qs.Commons

// Superfície de painel/popup: fundo, borda do tema e cantos arredondados.
Rectangle {
  color: Theme.background
  radius: Style.radius
  border.width: Style.borderWidth
  border.color: Theme.border
}
