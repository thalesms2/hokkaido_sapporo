pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Todos os ShellIpc vivos, para o shell responder pelo próprio socket
// (hsapporo shell <alvo> <método>) sem abrir um cliente `qs ipc` a cada chamada.
// Responde só o que o `qs ipc` responderia: o primeiro handler ativo do alvo e
// apenas as funções que ele declara (métodos herdados do QObject ficam de fora).
Singleton {
  id: root

  property var handlers: []
  property int revision: 0

  // funções de um IpcHandler vazio — nunca expostas
  IpcHandler { id: bare; enabled: false }
  readonly property var builtins: functionNames(bare)

  function functionNames(o) {
    var names = []
    for (var k in o) if (typeof o[k] === "function") names.push(k)
    return names
  }

  function register(h) { if (handlers.indexOf(h) < 0) handlers.push(h); revision++ }
  function unregister(h) { var i = handlers.indexOf(h); if (i >= 0) handlers.splice(i, 1); revision++ }
  function touch() { revision++ }

  // o primeiro handler registrado de um alvo é quem responde (um por monitor
  // gera cópias; o Quickshell avisaria sobre alvos duplicados)
  function leads(h, rev) {
    if (!h.target || handlers.indexOf(h) < 0) return false
    for (var i = 0; i < handlers.length; i++)
      if (handlers[i] && handlers[i].target === h.target) return handlers[i] === h
    return false
  }

  function declared(h) {
    return functionNames(h).filter(function(n) { return builtins.indexOf(n) < 0 && !/Changed$/.test(n) })
  }

  function targets() {
    var out = []
    for (var i = 0; i < handlers.length; i++) {
      var h = handlers[i]
      if (h && h.enabled && out.indexOf(h.target) < 0) out.push(h.target + ": " + declared(h).join(" "))
    }
    return out.sort()
  }

  // { ok: true, output } se rodou; { ok: false, error } se não
  function call(target, method, args) {
    var h = null
    for (var i = 0; i < handlers.length; i++)
      if (handlers[i] && handlers[i].enabled && handlers[i].target === target) { h = handlers[i]; break }
    if (!h) return { ok: false, error: "alvo desconhecido: " + target }
    if (declared(h).indexOf(method) < 0) return { ok: false, error: "método desconhecido: " + target + " " + method }
    if (h[method].length !== args.length)
      return { ok: false, error: target + " " + method + " espera " + h[method].length + " argumento(s)" }
    try {
      var r = h[method].apply(h, args)
      return { ok: true, output: r === undefined || r === null ? "" : String(r) }
    } catch (e) {
      return { ok: false, error: target + " " + method + ": " + e }
    }
  }
}
