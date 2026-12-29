import QtQuick
import qs.Commons

// Campo de texto de uma linha.
Rectangle {
  id: root
  property alias text: input.text
  property alias input: input
  property string placeholder: ""
  signal accepted()

  implicitHeight: Style.controlHeight
  implicitWidth: 240
  radius: Style.radiusSmall
  color: Theme.darkBackground
  border.width: 1
  border.color: input.activeFocus ? Theme.accent : Theme.muted

  TextInput {
    id: input
    anchors.fill: parent
    anchors.leftMargin: Style.padding
    anchors.rightMargin: Style.padding
    verticalAlignment: TextInput.AlignVCenter
    color: Theme.foreground
    selectionColor: Theme.selection
    selectedTextColor: Theme.selectionForeground
    font.family: Style.font
    font.pixelSize: Style.fontSize
    clip: true
    onAccepted: root.accepted()
  }
  Label {
    anchors.fill: input
    text: root.placeholder
    dim: true
    visible: input.text === "" && !input.preeditText
  }
}
