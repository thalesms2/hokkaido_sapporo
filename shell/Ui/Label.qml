import QtQuick
import qs.Commons

// Texto com a fonte e as cores do tema.
Text {
  property bool dim: false
  color: dim ? Theme.darkForeground : Theme.foreground
  font.family: Style.font
  font.pixelSize: Style.fontSize
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
}
