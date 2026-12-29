// Inatividade (no lugar do hypridle). Tempos em segundos no ~/.config/hokkaido_sapporo/shell.toml:
//   [idle]
//   lock = 600          # bloquear (0 = nunca). Vem DESLIGADO até você testar o lock (hsapporo shell lock test 30)
//   screen-off = 0      # desligar as telas (0 = nunca)
//   screen-off-cmd = 'hyprctl dispatch "hl.dsp.dpms({ action = \"off\" })"'
//   screen-on-cmd = 'hyprctl dispatch "hl.dsp.dpms({ action = \"on\" })"'
//   suspend = 1800      # suspender — só com o toggle "suspend" ligado
// O toggle "stay-awake" desliga tudo. Apps que pedem para manter a tela (vídeo) são respeitados.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.services

Scope {
  id: root
  readonly property bool awake: Toggles.isOn("stay-awake")
  readonly property int lockAfter: Config.get("idle.lock", 0)
  readonly property int screenOffAfter: Config.get("idle.screen-off", 0)
  readonly property int suspendAfter: Config.get("idle.suspend", 1800)
  readonly property string offCmd: Config.get("idle.screen-off-cmd", 'hyprctl dispatch "hl.dsp.dpms({ action = \\"off\\" })"')
  readonly property string onCmd: Config.get("idle.screen-on-cmd", 'hyprctl dispatch "hl.dsp.dpms({ action = \\"on\\" })"')

  IdleMonitor {
    enabled: !root.awake && root.lockAfter > 0
    timeout: Math.max(1, root.lockAfter)
    respectInhibitors: true
    onIsIdleChanged: if (isIdle) Quickshell.execDetached([Paths.bin, "shell", "lock", "lock"])
  }
  IdleMonitor {
    enabled: !root.awake && root.screenOffAfter > 0
    timeout: Math.max(1, root.screenOffAfter)
    respectInhibitors: true
    onIsIdleChanged: Quickshell.execDetached(["sh", "-c", isIdle ? root.offCmd : root.onCmd])
  }
  IdleMonitor {
    enabled: !root.awake && Toggles.isOn("suspend") && root.suspendAfter > 0
    timeout: Math.max(1, root.suspendAfter)
    respectInhibitors: true
    onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"])
  }

  ShellIpc {
    target: "idle"
    function status(): string {
      return "ficar acordado: " + (root.awake ? "sim" : "não") + "\nbloquear: " + (root.lockAfter > 0 ? root.lockAfter + " s" : "nunca") +
             "\ntela: " + (root.screenOffAfter > 0 ? root.screenOffAfter + " s" : "nunca") +
             "\nsuspender: " + (Toggles.isOn("suspend") && root.suspendAfter > 0 ? root.suspendAfter + " s" : "não")
    }
  }
}
