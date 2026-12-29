// Vitrine dos componentes de qs.Ui com as cores do tema atual.
// Abrir: hsapporo shell gallery toggle
import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

Scope {
  id: root

  OverlayPanel {
    id: panel
    namespace: "hokkaido_sapporo-gallery"
    panelWidth: 560
    panelHeight: 420

    Column {
      anchors.fill: parent
      spacing: Style.spacing

      Row {
        spacing: Style.spacing
        Icon { glyph: "󰏘"; color: Theme.accent; size: Style.fontHuge }
        Column {
          Label { text: "Galeria — tema " + Theme.name; font.pixelSize: Style.fontLarge; font.bold: true }
          Label { text: Theme.dark ? "modo escuro" : "modo claro"; dim: true }
        }
      }
      Separator { width: parent.width }

      Row {
        spacing: Style.spacingSmall
        Repeater {
          model: ["background", "lighterBackground", "foreground", "accent", "muted", "red", "orange", "yellow", "green", "cyan", "blue", "magenta"]
          Rectangle { width: 36; height: 36; radius: Style.radiusSmall; color: Theme[modelData]; border.color: Theme.muted; border.width: 1 }
        }
      }

      Row {
        spacing: Style.spacing
        Button { text: "Normal"; icon: "󰄬" }
        Button { text: "Destaque"; primary: true }
        Button { text: "Desligado"; enabled: false }
        IconButton { icon: "󰂚"; tooltip: "notificações" }
        IconButton { icon: "󰖔"; active: true }
      }

      Row {
        spacing: Style.spacing
        Toggle { id: t; checked: true; onToggled: v => checked = v; anchors.verticalCenter: parent.verticalCenter }
        Label { text: t.checked ? "ligado" : "desligado"; anchors.verticalCenter: parent.verticalCenter }
        Slider { id: s; value: 0.4; width: 200; onMoved: v => value = v; anchors.verticalCenter: parent.verticalCenter }
        Label { text: Math.round(s.value * 100) + "%"; anchors.verticalCenter: parent.verticalCenter }
      }

      TextField { width: parent.width; placeholder: "Digite algo…" }
      Label { text: "Esc ou clique fora para fechar"; dim: true; font.pixelSize: Style.fontSmall }
    }
  }

  ShellIpc {
    target: "gallery"
    function toggle(): string { panel.open = !panel.open; return panel.open ? "aberto" : "fechado" }
    function close(): string { panel.close(); return "fechado" }
  }
}
