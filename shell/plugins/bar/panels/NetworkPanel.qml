import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import qs.services

// Painel de rede (NetworkManager): conexão atual, endereço, dispositivos.
BarPopup {
  id: root
  namespace: "hokkaido_sapporo-network"
  panelWidth: 340
  onOpenChanged: if (open) Network.refresh()

  Column {
    width: parent.width
    spacing: Style.spacingSmall

    Row {
      spacing: Style.spacing
      Icon { glyph: Network.icon; size: Style.fontHuge; color: Network.connected ? Theme.accent : Theme.urgent }
      Column {
        anchors.verticalCenter: parent.verticalCenter
        Label { text: Network.connected ? Network.connectionName : "Sem conexão"; font.bold: true }
        Label { text: Network.connected ? (Network.type === "ethernet" ? "Cabeada" : Network.type) + " · " + Network.primary.device : "verifique o cabo"; dim: true; font.pixelSize: Style.fontSmall }
      }
    }

    Separator { width: parent.width; visible: Network.connected }
    Grid {
      visible: Network.connected
      columns: 2
      columnSpacing: Style.spacing
      rowSpacing: 2
      Label { text: "IPv4"; dim: true }
      Label { text: Network.ip4 || "—" }
      Label { text: "Gateway"; dim: true }
      Label { text: Network.gateway || "—" }
      Label { text: "DNS"; dim: true }
      Label { text: Network.dns.join(", ") || "—" }
    }

    Separator { width: parent.width }
    SectionHeader { text: "DISPOSITIVOS" }
    Repeater {
      model: Network.devices
      ListRow {
        required property var modelData
        width: parent.width
        icon: modelData.type === "ethernet" ? "󰈀" : modelData.type === "wifi" ? "󰤨" : "󰛳"
        text: modelData.device + (modelData.connection ? " — " + modelData.connection : "")
        detail: modelData.state
        selected: modelData.state === "connected"
      }
    }

    Button { text: "Editar conexões"; icon: "󰒓"; width: parent.width; onClicked: { root.closeRequested(); Network.openEditor() } }
  }
}
