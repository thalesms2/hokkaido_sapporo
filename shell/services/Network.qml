pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Rede via NetworkManager (nmcli). Atualiza com `nmcli monitor` e a cada 30 s.
Singleton {
  id: root

  property var devices: []           // [{ device, type, state, connection }]
  property var primary: null         // dispositivo conectado preferido (ethernet > wifi > outro)
  property string ip4: ""
  property string gateway: ""
  property var dns: []
  readonly property bool connected: !!primary
  readonly property string type: primary ? primary.type : ""
  readonly property string connectionName: primary ? primary.connection : ""

  readonly property string icon: !connected ? "󰤮" : type === "ethernet" ? "󰈀" : type === "wifi" ? "󰤨" : "󰛳"

  function refresh() { if (!devProc.running) devProc.running = true }

  property Process devProc: Process {
    command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"]
    stdout: StdioCollector {
      onStreamFinished: {
        var list = []
        text.trim().split("\n").forEach(function(l) {
          if (!l) return
          var f = l.replace(/\\:/g, "\u0001").split(":").map(s => s.replace(/\u0001/g, ":"))
          if (f[1] === "loopback" || f[1] === "bridge" || f[1] === "tun" || f[1] === "wireguard") return
          list.push({ device: f[0], type: f[1], state: f[2], connection: f[3] || "" })
        })
        root.devices = list
        var order = ["ethernet", "wifi"]
        var conn = list.filter(d => d.state === "connected")
        conn.sort((a, b) => (order.indexOf(a.type) + 1 || 9) - (order.indexOf(b.type) + 1 || 9))
        root.primary = conn.length ? conn[0] : null
        if (root.primary) { detail.command = ["nmcli", "-t", "-f", "IP4.ADDRESS,IP4.GATEWAY,IP4.DNS", "device", "show", root.primary.device]; detail.running = true }
        else { root.ip4 = ""; root.gateway = ""; root.dns = [] }
      }
    }
  }

  property Process detail: Process {
    stdout: StdioCollector {
      onStreamFinished: {
        var ip = "", gw = "", dns = []
        text.trim().split("\n").forEach(function(l) {
          var i = l.indexOf(":"); var k = l.slice(0, i), v = l.slice(i + 1)
          if (k.indexOf("IP4.ADDRESS") === 0 && !ip) ip = v
          else if (k === "IP4.GATEWAY") gw = v
          else if (k.indexOf("IP4.DNS") === 0) dns.push(v)
        })
        root.ip4 = ip; root.gateway = gw; root.dns = dns
      }
    }
  }

  // eventos do NetworkManager → reler (com pequeno atraso para agrupar)
  property Process monitor: Process {
    running: true
    command: ["nmcli", "monitor"]
    stdout: SplitParser { onRead: debounce.restart() }
    onExited: restartMonitor.start()
  }
  property Timer restartMonitor: Timer { interval: 5000; onTriggered: root.monitor.running = true }
  property Timer debounce: Timer { interval: 400; onTriggered: root.refresh() }
  property Timer poll: Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

  function openEditor() { Quickshell.execDetached(["nm-connection-editor"]) }
}
