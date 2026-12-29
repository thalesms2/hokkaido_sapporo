// Criador de lembretes. Abrir: hsapporo reminder new (ou hsapporo shell reminders create).
// Tempo: 25 (minutos), 1h30m, 90s. Enter cria, Tab troca de campo, Esc fecha.
import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import qs.services

Scope {
  id: root

  function submit() {
    var t = when.text.trim(), msg = what.text.trim()
    if (!/^(\d+(\.\d+)?|(\d+h)?(\d+m(in)?)?(\d+s)?)$/i.test(t) || t === "") { error.text = "tempo inválido (ex.: 25, 1h30m, 90s)"; return }
    Reminders.create(t, msg || "Lembrete")
    panel.close()
  }

  OverlayPanel {
    id: panel
    namespace: "hokkaido_sapporo-reminder-new"
    panelWidth: 460
    panelHeight: 230

    Column {
      anchors.fill: parent
      spacing: Style.spacing
      Row {
        spacing: Style.spacing
        Icon { glyph: "󰀠"; color: Theme.magenta; size: Style.fontHuge }
        Label { text: "Novo lembrete"; font.bold: true; font.pixelSize: Style.fontLarge; anchors.verticalCenter: parent.verticalCenter }
      }
      Row {
        width: parent.width
        spacing: Style.spacing
        TextField {
          id: when
          width: 110
          placeholder: "minutos"
          onAccepted: root.submit()
          input.KeyNavigation.tab: what.input
          input.Keys.onEscapePressed: panel.close()
        }
        TextField {
          id: what
          width: parent.width - 110 - Style.spacing
          placeholder: "mensagem"
          onAccepted: root.submit()
          input.KeyNavigation.tab: when.input
          input.Keys.onEscapePressed: panel.close()
        }
      }
      Row {
        spacing: Style.spacingSmall
        Repeater {
          model: ["5", "10", "25", "45", "1h"]
          Button { required property string modelData; text: modelData; onClicked: { when.text = modelData; what.input.forceActiveFocus() } }
        }
      }
      Label { id: error; color: Theme.urgent; visible: text !== ""; font.pixelSize: Style.fontSmall }
    }
  }

  ShellIpc {
    target: "reminders"
    function create(): string {
      when.text = ""; what.text = ""; error.text = ""
      panel.open = true
      when.input.forceActiveFocus()
      return "aberto"
    }
    function count(): string { return String(Reminders.count) }
  }
}
