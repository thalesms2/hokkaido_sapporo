import QtQuick
import qs.Commons

// Ícone de fonte (Nerd Font): Icon { glyph: "󰕾" }
Text {
  property string glyph: ""
  property real size: Style.fontLarge
  text: glyph
  color: Theme.foreground
  font.family: Style.iconFont
  font.pixelSize: size
  horizontalAlignment: Text.AlignHCenter
  verticalAlignment: Text.AlignVCenter
}
