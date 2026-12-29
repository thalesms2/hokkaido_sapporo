// Avisos de notificação no canto superior direito do monitor com foco.
// Histórico e "não perturbe": painel do sino na barra. IPC: hsapporo shell notifications <método>
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.Commons
import qs.services

Scope {
  id: root

  PanelWindow {
    screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name) || Quickshell.screens[0]
    visible: Notifications.popups.length > 0
    anchors { top: true; right: true }
    margins { top: Style.spacing; right: Style.spacing }
    implicitWidth: 380
    implicitHeight: column.implicitHeight
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.namespace: "hokkaido_sapporo-notifications"
    WlrLayershell.layer: WlrLayer.Overlay

    Column {
      id: column
      width: parent.width
      spacing: Style.spacing
      Repeater {
        model: Notifications.popups
        Toast {
          required property var modelData
          notification: modelData
          width: column.width
          onClosed: Notifications.dismissPopup(modelData)
        }
      }
    }
  }

  ShellIpc {
    target: "notifications"
    function count(): string { return String(Notifications.count) }
    function clear(): string { Notifications.clear(); return "ok" }
    function dnd(): string { Notifications.setDnd(!Notifications.dnd); return Notifications.dnd ? "ligado" : "desligado" }
    function dismissAll(): string { Notifications.popups = []; return "ok" }
    function restore(): string { Notifications.restore(3); return "ok" }

    // para o menu no walker (hsapporo notifications menu): histórico em JSON, mais nova primeiro
    function list(): string {
      return JSON.stringify(Notifications.history.slice().reverse().map(n => ({
        id: n.id,
        app: n.appName || "",
        summary: n.summary || "",
        body: String(n.body || "").replace(/<[^>]+>/g, "").replace(/\s+/g, " ").trim(),
        critical: n.urgency === NotificationUrgency.Critical,
        time: Notifications.arrivedAt[n.id] || 0,
        actions: n.actions.map(a => ({ id: a.identifier, text: a.text })),
        code: Notifications.codeOf(n)
      })))
    }
    // ação numa notificação: default | focus | dismiss | code | <identificador da ação>
    function act(id: string, action: string): string {
      var n = Notifications.history.find(x => String(x.id) === id)
      if (!n) return "não encontrada"
      if (action === "dismiss") { n.dismiss(); Notifications.dismissPopup(n); return "dispensada" }
      if (action === "code") { var c = Notifications.codeOf(n); if (c) Notifications.copyCode(c); return c ? "copiado" : "sem código" }
      if (action === "focus") return Notifications.focusSource(n) ? "ok" : "janela não encontrada"
      var a = n.actions.find(x => x.identifier === (action === "default" ? "default" : action))
      if (a) { a.invoke(); return "ok" }
      if (action === "default") return Notifications.focusSource(n) ? "ok" : "sem ação"
      return "ação não encontrada"
    }
  }
}
