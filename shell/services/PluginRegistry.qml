pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Descobre os plugins em <shell>/plugins/<id>/manifest.json:
//   { "name": "…", "description": "…", "entry": "Main.qml", "enabled": true }
// `enabled` é o padrão; o usuário liga/desliga em [plugins] no shell.toml.
// O shell instancia `entry` de cada plugin ligado (ver shell.qml).
Singleton {
  id: root

  property var all: []          // todos os plugins encontrados
  readonly property var active: all.filter(function(p) { return Config.pluginEnabled(p.id, p.enabled) })
  property string error: ""

  function find(id) {
    for (var i = 0; i < all.length; i++) if (all[i].id === id) return all[i]
    return null
  }

  function rescan() { scan.running = true }

  property Process scan: Process {
    running: true
    command: ["sh", "-c",
      "cd \"$1\" 2>/dev/null || exit 0; for f in */manifest.json; do [ -f \"$f\" ] || continue; " +
      "printf '%s\\t' \"${f%/manifest.json}\"; tr -d '\\n' < \"$f\"; echo; done",
      "sh", Paths.shellDir + "/plugins"]
    stdout: StdioCollector {
      onStreamFinished: {
        var out = [], errs = []
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          var tab = lines[i].indexOf("\t")
          if (tab < 0) continue
          var id = lines[i].slice(0, tab)
          try {
            var m = JSON.parse(lines[i].slice(tab + 1))
            out.push({
              id: id,
              name: m.name || id,
              description: m.description || "",
              entry: m.entry || "Main.qml",
              enabled: m.enabled !== false,
              url: "file://" + Paths.shellDir + "/plugins/" + id + "/" + (m.entry || "Main.qml")
            })
          } catch (e) {
            errs.push(id + ": manifest.json inválido (" + e + ")")
          }
        }
        out.sort(function(a, b) { return a.id < b.id ? -1 : 1 })
        root.error = errs.join("; ")
        if (errs.length) console.warn("plugins: " + root.error)
        root.all = out
      }
    }
  }
}
