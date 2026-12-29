pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Brilho dos monitores externos via DDC/CI (ddcutil). O DDC é lento (~100–300 ms),
// então cada monitor tem fila própria e o valor é aplicado com atraso (debounce).
// Monitores que não respondem ao DDC ficam de fora.
Singleton {
  id: root

  property var displays: ({})   // conector (ex.: "DP-1") → { bus, model, value, max }
  property bool detecting: false
  property int revision: 0      // muda quando qualquer valor muda (para bindings)

  function has(connector) { return !!displays[connector] }
  function value(connector) { var d = displays[connector]; return d ? d.value / (d.max || 100) : 0 }

  function detect() { if (!detectProc.running) { detecting = true; detectProc.running = true } }

  property Process detectProc: Process {
    running: true
    command: ["ddcutil", "detect", "--terse"]
    stdout: StdioCollector {
      onStreamFinished: {
        var out = {}, blocks = text.split(/\n\s*\n/)
        blocks.forEach(function(b) {
          if (!/^Display \d+/.test(b.trim())) return     // "Invalid display" fica de fora
          var bus = (b.match(/\/dev\/i2c-(\d+)/) || [])[1]
          var conn = (b.match(/DRM connector:\s*card\d+-(\S+)/) || [])[1]
          var model = (b.match(/Monitor:\s*([^\n]+)/) || [])[1] || ""
          if (bus && conn) out[conn] = { bus: bus, model: model.split(":").slice(0, 2).join(" "), value: 50, max: 100 }
        })
        root.displays = out
        root.detecting = false
        root.queue = Object.keys(out).map(c => ({ conn: c, get: true }))
        root.pump()
      }
    }
  }

  // ── fila de comandos (um ddcutil por vez) ──────────────────────────────────
  property var queue: []
  property var pending: ({})    // conector → valor a aplicar

  function pump() {
    if (worker.running || queue.length === 0) return
    var job = queue.shift()
    var d = displays[job.conn]
    if (!d) return pump()
    worker.job = job
    worker.command = job.get
      ? ["ddcutil", "--bus", d.bus, "--terse", "getvcp", "10"]
      : ["ddcutil", "--bus", d.bus, "--noverify", "setvcp", "10", String(job.value)]
    worker.running = true
  }

  property Process worker: Process {
    property var job: null
    stdout: StdioCollector {
      onStreamFinished: {
        var j = root.worker.job
        if (j && j.get) {
          var m = text.match(/VCP 10 C (\d+) (\d+)/)
          if (m && root.displays[j.conn]) { root.displays[j.conn].value = Number(m[1]); root.displays[j.conn].max = Number(m[2]) || 100; root.revision++ }
        }
      }
    }
    onExited: root.pump()
  }

  // valor 0..1; aplicado depois de 250 ms sem novas mudanças
  function set(connector, v) {
    var d = displays[connector]
    if (!d) return
    d.value = Math.round(Math.max(0, Math.min(1, v)) * (d.max || 100))
    revision++
    var p = pending; p[connector] = d.value; pending = p
    applyTimer.restart()
  }

  function step(connector, delta) { set(connector, value(connector) + delta) }

  property Timer applyTimer: Timer {
    interval: 250
    onTriggered: {
      for (var c in root.pending) {
        root.queue = root.queue.filter(j => j.get || j.conn !== c)
        root.queue.push({ conn: c, get: false, value: root.pending[c] })
      }
      root.pending = {}
      root.pump()
    }
  }
}
