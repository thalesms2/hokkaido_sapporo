pragma Singleton
import QtQuick
import Quickshell

// Caminhos do hokkaido_sapporo (XDG).
Singleton {
  readonly property string home: Quickshell.env("HOME")
  readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config"
  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || home + "/.local/state"
  readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || home + "/.cache"
  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

  // pasta do shell (o próprio repo/shell, ou o link em ~/.config/quickshell/hokkaido_sapporo)
  readonly property string shellDir: String(Quickshell.shellDir).replace(/^file:\/\//, "").replace(/\/$/, "")
  // raiz do projeto: $HOKKAIDO_SAPPORO_PATH ou a pasta acima do shell (resolvendo o link)
  readonly property string root: Quickshell.env("HOKKAIDO_SAPPORO_PATH")
    || (/\/shell$/.test(shellDir) ? shellDir.replace(/\/shell$/, "") : home + "/.local/share/hokkaido_sapporo")
  readonly property string bin: root + "/bin/hsapporo"

  readonly property string config: configHome + "/hokkaido_sapporo"
  readonly property string userShellConfig: config + "/shell.toml"
  readonly property string state: stateHome + "/hokkaido_sapporo"
  readonly property string cache: cacheHome + "/hokkaido_sapporo"
  // gerado por `hsapporo theme set` (app "shell")
  readonly property string themeFile: shellDir + "/theme.toml"
  readonly property string ipcSocket: runtimeDir + "/hokkaido_sapporo/shell-" + (Quickshell.env("WAYLAND_DISPLAY") || "wayland") + ".sock"
}
