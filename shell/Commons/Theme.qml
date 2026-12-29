pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Cores do shell. Vêm de theme.toml (gerado por `hsapporo theme set`, app "shell")
// e são relidas ao vivo quando o tema muda. Sem o arquivo, usa uma paleta escura padrão.
Singleton {
  id: root

  property string name: "padrão"
  property string mode: "dark"
  readonly property bool dark: mode !== "light"

  property color background: "#1a1b26"
  property color darkBackground: "#13141c"
  property color darkerBackground: "#0e0e14"
  property color lighterBackground: "#24283b"
  property color foreground: "#a9b1d6"
  property color darkForeground: "#565f89"
  property color lightForeground: "#b4bee6"
  property color brightForeground: "#c0caf5"
  property color accent: "#7aa2f7"
  property color muted: "#414868"
  property color selection: "#292e42"
  property color selectionForeground: "#c0caf5"
  property color cursor: "#c0caf5"
  property color red: "#f7768e"
  property color orange: "#eb927b"
  property color yellow: "#e0af68"
  property color green: "#9ece6a"
  property color cyan: "#449dab"
  property color blue: "#7aa2f7"
  property color magenta: "#ad8ee6"
  property color brown: "#75493d"
  property color brightRed: "#ff7a93"
  property color brightYellow: "#ff9e64"
  property color brightGreen: "#b9f27c"
  property color brightCyan: "#0db9d7"
  property color brightBlue: "#7da6ff"
  property color brightMagenta: "#bb9af7"
  property color iconMark: "#7aa2f7"

  // papéis usados pelos componentes
  readonly property color urgent: red
  readonly property color warning: yellow
  readonly property color success: green
  readonly property color surface: background
  readonly property color surfaceAlt: lighterBackground
  readonly property color border: Util.alpha(accent, 0.9)
  readonly property color hover: Util.alpha(foreground, dark ? 0.08 : 0.10)
  readonly property color pressed: Util.alpha(foreground, dark ? 0.14 : 0.16)
  readonly property color scrim: Util.alpha(darkerBackground, 0.5)

  signal changed()

  readonly property var keyMap: ({
    "background": "background", "dark_background": "darkBackground", "darker_background": "darkerBackground",
    "lighter_background": "lighterBackground", "foreground": "foreground", "dark_foreground": "darkForeground",
    "light_foreground": "lightForeground", "bright_foreground": "brightForeground", "accent": "accent",
    "muted": "muted", "selection": "selection", "selection_foreground": "selectionForeground", "cursor": "cursor",
    "red": "red", "orange": "orange", "yellow": "yellow", "green": "green", "cyan": "cyan", "blue": "blue",
    "magenta": "magenta", "brown": "brown", "bright_red": "brightRed", "bright_yellow": "brightYellow",
    "bright_green": "brightGreen", "bright_cyan": "brightCyan", "bright_blue": "brightBlue",
    "bright_magenta": "brightMagenta", "icon_mark": "iconMark"
  })

  function load(text) {
    var t = Toml.parse(text)
    if (typeof t.theme === "string") root.name = t.theme
    if (typeof t.mode === "string") root.mode = t.mode
    root.iconMark = typeof t["palette.icon_mark"] === "string" ? t["palette.icon_mark"] : (t["palette.accent"] || root.accent)
    for (var k in keyMap) {
      var v = t["palette." + k]
      if (typeof v === "string" && /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.test(v)) root[keyMap[k]] = v
    }
    changed()
  }

  property FileView file: FileView {
    path: Paths.themeFile
    blockLoading: true
    watchChanges: true
    printErrors: false
    // a troca de tema substitui o arquivo (mv): reler para pegar o conteúdo novo
    onFileChanged: reload()
    onLoaded: root.load(text())
  }

  function reload() { file.reload() }
}
