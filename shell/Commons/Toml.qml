pragma Singleton
import QtQuick
import Quickshell

// Leitor de TOML simples (o que o hokkaido_sapporo gera e espera do usuário):
// [seção] / [seção.sub], chave = "texto" | 'texto' | número | true/false | [lista].
// Devolve um dicionário plano: { "seção.chave": valor }. Chaves fora de seção ficam sem prefixo.
Singleton {
  function scalar(raw) {
    var v = raw.trim()
    if (/^".*"$/.test(v) || /^'.*'$/.test(v)) return v.slice(1, -1).replace(/\\"/g, '"').replace(/\\\\/g, "\\")
    if (v === "true") return true
    if (v === "false") return false
    if (/^-?\d+(\.\d+)?$/.test(v)) return Number(v)
    return v
  }

  function stripComment(v) {
    var out = "", quote = ""
    for (var i = 0; i < v.length; i++) {
      var c = v.charAt(i)
      if (quote) { if (c === quote && v.charAt(i - 1) !== "\\") quote = ""; out += c; continue }
      if (c === '"' || c === "'") { quote = c; out += c; continue }
      if (c === "#") break
      out += c
    }
    return out.trim()
  }

  function splitList(inner) {
    var items = [], cur = "", quote = ""
    for (var i = 0; i < inner.length; i++) {
      var c = inner.charAt(i)
      if (quote) { cur += c; if (c === quote) quote = ""; continue }
      if (c === '"' || c === "'") { quote = c; cur += c; continue }
      if (c === ",") { if (cur.trim()) items.push(scalar(cur)); cur = ""; continue }
      cur += c
    }
    if (cur.trim()) items.push(scalar(cur))
    return items
  }

  function parse(text) {
    var out = {}, section = ""
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var line = stripComment(lines[i])
      if (!line) continue
      var sec = line.match(/^\[\s*([A-Za-z0-9_.-]+)\s*\]$/)
      if (sec) { section = sec[1]; continue }
      var kv = line.match(/^([A-Za-z0-9_-]+)\s*=\s*(.*)$/)
      if (!kv) continue
      var val = kv[2]
      // lista em várias linhas
      if (val.charAt(0) === "[" && val.indexOf("]") < 0) {
        while (++i < lines.length) {
          var more = stripComment(lines[i])
          val += " " + more
          if (more.indexOf("]") >= 0) break
        }
      }
      var key = section ? section + "." + kv[1] : kv[1]
      out[key] = val.charAt(0) === "[" ? splitList(val.replace(/^\[|\]$/g, "")) : scalar(val)
    }
    return out
  }
}
