pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Hyprland
import qs.Commons

// Servidor de notificações (org.freedesktop.Notifications). Só registra no D-Bus
// quando o plugin "notifications" está ligado — e só um programa pode ser o
// servidor (o swaync precisa estar parado).
Singleton {
  id: root

  readonly property bool enabled: Config.pluginEnabled("notifications", true)
  // "não perturbe" é o toggle dnd (hsapporo toggle dnd)
  readonly property bool dnd: Toggles.isOn("dnd") && Toggles.flags !== null
  function setDnd(v) { Toggles.set("dnd", v) }

  // toasts na tela (as que chegaram e ainda não expiraram)
  property var popups: []
  readonly property var history: loader.item ? loader.item.trackedNotifications.values : []
  readonly property int count: history.length

  signal arrived(var notification)

  function dismissPopup(n) { popups = popups.filter(p => p !== n) }

  // hora de chegada (histórico de 1 dia) e as mais recentes para "trazer de volta"
  property var arrivedAt: ({})
  function restore(k) { popups = history.slice(-k).reverse() }
  property Timer prune: Timer {
    interval: 3600 * 1000; repeat: true; running: true
    onTriggered: {
      var limit = Date.now() - 24 * 3600 * 1000
      root.history.slice().forEach(n => { if ((root.arrivedAt[n.id] || Date.now()) < limit) n.dismiss() })
    }
  }

  // código de verificação (2FA/OTP) na notificação → botão "copiar"
  function codeOf(n) {
    var text = (n.summary || "") + " " + String(n.body || "").replace(/<[^>]+>/g, " ")
    if (!/c[óo]digo|code|verifica|otp|pin|token|senha|2fa|login/i.test(text)) return ""
    var m = text.match(/(?:^|[^\d])(\d{4,8})(?!\d)/) || text.match(/\b([A-Z0-9]{6,8})\b/)
    return m ? m[1] : ""
  }
  // copia sem entrar no histórico (--sensitive) e limpa em 1 min se ainda estiver lá
  function copyCode(code) {
    Quickshell.execDetached(["sh", "-c",
      'printf %s "$1" | wl-copy --sensitive; sleep 60; [ "$(wl-paste -n 2>/dev/null)" = "$1" ] && wl-copy --clear', "sh", code])
  }

  // leva à janela do app que notificou (pela classe = desktopEntry ou nome do app)
  function focusSource(n) {
    var want = [String(n.desktopEntry || "").toLowerCase(), String(n.appName || "").toLowerCase()].filter(x => x)
    var tl = Hyprland.toplevels.values.find(t => {
      var c = String(t.lastIpcObject && t.lastIpcObject["class"] || "").toLowerCase()
      return c && want.some(w => c === w || c.endsWith("." + w) || c.indexOf(w) >= 0)
    })
    if (tl) Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + tl.address + '" })')
    return !!tl
  }
  function clear() { history.slice().forEach(n => n.dismiss()); popups = [] }

  LazyLoader {
    id: loader
    active: root.enabled
    NotificationServer {
      keepOnReload: true
      bodySupported: true
      bodyMarkupSupported: true
      bodyHyperlinksSupported: true
      bodyImagesSupported: false
      actionsSupported: true
      actionIconsSupported: false
      imageSupported: true
      persistenceSupported: true
      inlineReplySupported: false

      onNotification: function(n) {
        n.tracked = true        // fica no histórico até ser dispensada
        var at = Object.assign({}, root.arrivedAt); at[n.id] = Date.now(); root.arrivedAt = at
        root.arrived(n)
        // não perturbe: guarda no histórico, mas só críticas aparecem na tela
        if (root.dnd && n.urgency !== NotificationUrgency.Critical) return
        if (n.transient && root.dnd) return
        root.popups = [n].concat(root.popups).slice(0, 6)
      }
    }
  }

  // ícone do app: nome de ícone do tema ou caminho
  function iconSource(n) {
    if (n.image) return n.image
    var i = n.appIcon || ""
    if (!i) return ""
    if (i.indexOf("/") === 0) return "file://" + i
    if (i.indexOf("file://") === 0 || i.indexOf("image://") === 0) return i
    return Quickshell.iconPath(i, true)
  }
}
