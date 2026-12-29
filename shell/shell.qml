//@ pragma UseQApplication
// hokkaido_sapporo — shell Quickshell.
//
// Rodar:   qs -c hokkaido_sapporo           (depois de `tools/install.sh`)
//          qs -p ~/gh/hokkaido_sapporo/shell (direto do repo)
// Falar:   hsapporo shell <alvo> <método> [args…]   ex.: hsapporo shell shell ping
//
// O núcleo carrega: cores do tema (Commons/Theme), config do usuário (Commons/Config),
// o socket de IPC e os plugins ligados (shell/plugins/<id>/manifest.json).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.services

ShellRoot {
  id: shell

  readonly property string version: "0.1.0"
  readonly property double startedAt: Date.now()

  // ── plugins ────────────────────────────────────────────────────────────────
  // um LazyLoader por plugin ligado; ligar/desligar no shell.toml tem efeito na hora
  property var loaders: ({})

  Instantiator {
    model: PluginRegistry.active
    delegate: LazyLoader {
      required property var modelData
      readonly property string pluginId: modelData.id
      active: true
      component: Qt.createComponent(modelData.url, Component.PreferSynchronous)
      Component.onCompleted: {
        if (component && component.status === Component.Error)
          console.warn("plugin " + pluginId + ": " + component.errorString())
        var l = shell.loaders; l[pluginId] = this; shell.loaders = l
      }
      Component.onDestruction: { var l = shell.loaders; delete l[pluginId]; shell.loaders = l }
    }
  }

  // ── IPC: socket próprio (rápido) ───────────────────────────────────────────
  // Protocolo: campos separados por \x1f, mensagem terminada por \x1e.
  //   pedido:   alvo \x1f método \x1f arg… \x1e
  //   resposta: OK \x1f saída \x1e   |   ERR \x1f mensagem \x1e
  property bool socketDirReady: false

  SocketServer {
    active: shell.socketDirReady
    path: Paths.ipcSocket
    handler: Socket {
      id: conn
      parser: SplitParser {
        splitMarker: "\u001e"
        onRead: function(data) {
          var f = String(data).split("\u001f")
          var r = f.length >= 2 ? IpcRegistry.call(f[0], f[1], f.slice(2)) : { ok: false, error: "pedido inválido" }
          conn.write((r.ok ? "OK\u001f" + r.output : "ERR\u001f" + r.error) + "\u001e")
          conn.flush()
          conn.connected = false
        }
      }
    }
  }

  // o socket precisa da pasta em $XDG_RUNTIME_DIR (e de não haver socket velho de outra instância)
  Process {
    running: true
    command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && rm -f \"$1\"", "sh", Paths.ipcSocket]
    onExited: shell.socketDirReady = true
  }

  // ── alvo "shell" ───────────────────────────────────────────────────────────
  ShellIpc {
    target: "shell"

    function ping(): string { return "pong" }
    function version(): string { return shell.version }
    function uptime(): string { return String(Math.round((Date.now() - shell.startedAt) / 1000)) }
    function targets(): string { return IpcRegistry.targets().join("\n") }
    function plugins(): string {
      return PluginRegistry.all.map(function(p) {
        var on = Config.pluginEnabled(p.id, p.enabled)
        var loaded = shell.loaders[p.id] && shell.loaders[p.id].item ? "carregado" : (on ? "falhou" : "-")
        return p.id + "\t" + (on ? "ligado" : "desligado") + "\t" + loaded + "\t" + p.description
      }).join("\n")
    }
    function rescan(): string { PluginRegistry.rescan(); return "ok" }
    function paths(): string {
      return "shell\t" + Paths.shellDir + "\nprojeto\t" + Paths.root + "\ntema\t" + Paths.themeFile +
             "\nconfig\t" + Paths.userShellConfig + "\nsocket\t" + Paths.ipcSocket
    }
  }

  ShellIpc {
    target: "recorder"
    function toggle(): string { Recorder.toggle(); return Recorder.recording ? "parando" : "gravando" }
    function start(): string { Recorder.start(true); return "gravando" }
    function startMute(): string { Recorder.start(false); return "gravando (sem áudio)" }
    function stop(): string { Recorder.stop(); return "parando" }
    function status(): string { return Recorder.recording ? "gravando " + Recorder.elapsed + " → " + Recorder.file : "parado" }
  }

  ShellIpc {
    target: "updates"
    function count(): string { return String(Updates.count) }
    function list(): string { return Updates.repo.concat(Updates.aur).join("\n") }
    function check(): string { Updates.check(); return "verificando" }
  }

  ShellIpc {
    target: "theme"
    function reload(): string { Theme.reload(); return Theme.name }
    function name(): string { return Theme.name }
    function color(key: string): string {
      var v = Theme[key]
      return v === undefined ? "" : String(v)
    }
  }
}
