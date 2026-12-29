// Tela de bloqueio. IPC:
//   hsapporo shell lock lock          bloqueia
//   hsapporo shell lock preview       mostra a tela sem bloquear (senha certa ou Esc fecha)
//   hsapporo shell lock test 30       bloqueia e destrava sozinho em 30 s (para testar com segurança)
//
// Senha via PAM com o arquivo do projeto: pam/hokkaido_sapporo-lock (sem /etc/pam.d).
// Se o shell cair com a tela bloqueada, o Hyprland mantém tudo bloqueado (segurança):
// num TTY, `hyprctl --instance 0 eval 'hl.config({ misc = { allow_session_lock_restore = true } })'`
// e reiniciar o shell (`hsapporo shell restart`).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pam
import qs.Commons
import qs.services

Scope {
  id: root

  readonly property string userName: Quickshell.env("USER")
  property string buffer: ""
  property bool busy: false
  property bool failed: false
  property string message: ""
  property bool previewing: false
  property int testSeconds: 0
  property int testLeft: 0
  // wallpaper atual do modo shell (fase 4.2); vazio = só a cor do tema
  readonly property string wallpaper: { var m = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""; var p = Wallpaper.displayImage(m); return p ? "file://" + p : "" }

  function lock() { reset(); sessionLock.locked = true }
  function unlock() { sessionLock.locked = false; previewing = false; testSeconds = 0; reset() }
  function reset() { buffer = ""; busy = false; failed = false; message = "" }

  function submit() {
    if (busy || buffer === "") return
    busy = true; failed = false; message = ""
    pam.start()
  }

  PamContext {
    id: pam
    config: "hokkaido_sapporo-lock"
    configDirectory: Paths.root + "/pam"
    user: root.userName
    onResponseRequiredChanged: if (responseRequired) { respond(root.buffer) }
    onCompleted: function(result) {
      root.busy = false
      if (result === PamResult.Success) { root.unlock(); return }
      root.failed = true
      root.buffer = ""
      root.message = "Senha incorreta"
    }
    onError: function(err) {
      root.busy = false; root.failed = true; root.buffer = ""
      root.message = "Erro no PAM: " + PamError.toString(err)
    }
  }

  WlSessionLock {
    id: sessionLock
    locked: false
    WlSessionLockSurface {
      id: surface
      LockView {
        anchors.fill: parent
        service: root
        primary: Hyprland.focusedMonitor && surface.screen && surface.screen.name === Hyprland.focusedMonitor.name
      }
    }
  }

  // pré-visualização: mesma tela numa camada comum (não bloqueia a sessão)
  PanelWindow {
    visible: root.previewing
    screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name) || Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "hokkaido_sapporo-lock-preview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    LockView {
      anchors.fill: parent
      service: root
      primary: true
      Keys.onEscapePressed: root.unlock()
      focus: true
    }
  }

  Timer {
    interval: 1000; repeat: true
    running: root.testSeconds > 0 && sessionLock.locked
    onTriggered: { root.testLeft--; if (root.testLeft <= 0) root.unlock() }
  }

  ShellIpc {
    target: "lock"
    function lock(): string { root.lock(); return "bloqueado" }
    function preview(): string { root.reset(); root.previewing = true; return "pré-visualização" }
    function test(seconds: string): string {
      var s = Math.max(5, Math.min(300, parseInt(seconds) || 30))
      root.testSeconds = s; root.testLeft = s
      root.lock()
      return "bloqueado por até " + s + " s"
    }
    function status(): string { return sessionLock.locked ? "bloqueado" : "livre" }
  }
}
