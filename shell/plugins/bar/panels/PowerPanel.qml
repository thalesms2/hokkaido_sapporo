import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import qs.services

// Perfil de energia e ações de sessão (as perigosas pedem confirmação).
BarPopup {
  id: root
  namespace: "hokkaido_sapporo-power"
  panelWidth: 300
  property string confirming: ""
  onOpenChanged: confirming = ""

  Column {
    width: parent.width
    spacing: Style.spacingSmall

    SectionHeader { text: "PERFIL DE ENERGIA" }
    Row {
      width: parent.width
      spacing: Style.spacingSmall
      Repeater {
        model: Power.profiles
        Button {
          required property string modelData
          width: (parent.width - Style.spacingSmall * 2) / 3
          icon: Power.profileIcons[modelData]
          text: ""
          primary: Power.profile === modelData
          onClicked: Power.setProfile(modelData)
        }
      }
    }
    Label { text: Power.profileNames[Power.profile] || Power.profile; dim: true; font.pixelSize: Style.fontSmall }

    Separator { width: parent.width }
    SectionHeader { text: "SESSÃO" }
    Repeater {
      model: Power.actions
      ListRow {
        required property var modelData
        width: parent.width
        icon: modelData.icon
        text: root.confirming === modelData.id ? "Clique de novo para " + modelData.name.toLowerCase() : modelData.name
        selected: root.confirming === modelData.id
        onClicked: {
          if (modelData.confirm && root.confirming !== modelData.id) { root.confirming = modelData.id; return }
          root.closeRequested()
          Power.run(modelData.id)
        }
      }
    }
  }
}
