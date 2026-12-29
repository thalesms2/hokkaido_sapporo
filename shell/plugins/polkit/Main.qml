// Agente polkit: quando um programa pede privilégio (pkexec, systemctl, montar disco…),
// mostra o pedido de senha no monitor com foco.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import qs.Commons
import qs.Ui

Scope {
  id: root

  PolkitAgent { id: agent }
  readonly property var flow: agent.flow

  ShellIpc {
    target: "polkit"
    function status(): string { return agent.isRegistered ? "registrado" : "não registrado (outro agente ativo?)" }
    function cancel(): string { if (root.flow) root.flow.cancelAuthenticationRequest(); return "ok" }
  }

  PanelWindow {
    screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name) || Quickshell.screens[0]
    visible: !!root.flow && !root.flow.isCompleted
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.scrim
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "hokkaido_sapporo-polkit"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    onVisibleChanged: if (visible) { pass.text = ""; pass.input.forceActiveFocus() }

    Card {
      anchors.centerIn: parent
      width: 440
      height: body.implicitHeight + Style.padding * 2
      border.color: root.flow && root.flow.failed ? Theme.urgent : Theme.border

      Column {
        id: body
        x: Style.padding; y: Style.padding
        width: parent.width - Style.padding * 2
        spacing: Style.spacing

        Row {
          spacing: Style.spacing
          Icon { glyph: "󰒃"; size: Style.fontHuge; color: Theme.accent }
          Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: "Autenticação necessária"; font.bold: true; font.pixelSize: Style.fontLarge }
            Label { text: root.flow ? root.flow.actionId : ""; dim: true; font.pixelSize: Style.fontSmall }
          }
        }
        Label { width: parent.width; text: root.flow ? root.flow.message : ""; wrapMode: Text.Wrap }
        Label {
          width: parent.width
          visible: text !== ""
          text: root.flow && root.flow.supplementaryMessage ? root.flow.supplementaryMessage : (root.flow && root.flow.failed ? "Senha incorreta, tente de novo." : "")
          color: root.flow && (root.flow.supplementaryIsError || root.flow.failed) ? Theme.urgent : Theme.darkForeground
          wrapMode: Text.Wrap
        }
        Label {
          visible: root.flow && root.flow.selectedIdentity
          text: root.flow && root.flow.selectedIdentity ? "Usuário: " + root.flow.selectedIdentity.displayName : ""
          dim: true
        }
        TextField {
          id: pass
          width: parent.width
          placeholder: root.flow && root.flow.inputPrompt ? root.flow.inputPrompt.replace(/:\s*$/, "") : "Senha"
          input.echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
          enabled: root.flow && root.flow.isResponseRequired
          onAccepted: submitBtn.clicked()
          input.Keys.onEscapePressed: root.flow.cancelAuthenticationRequest()
        }
        Row {
          anchors.right: parent.right
          spacing: Style.spacing
          Button { text: "Cancelar"; onClicked: root.flow.cancelAuthenticationRequest() }
          Button {
            id: submitBtn
            text: "Autenticar"
            primary: true
            enabled: root.flow && root.flow.isResponseRequired
            onClicked: { root.flow.submit(pass.text); pass.text = "" }
          }
        }
      }
    }
  }
}
