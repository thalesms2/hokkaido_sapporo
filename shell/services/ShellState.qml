pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Estado persistente pequeno do shell (não perturbe etc.):
// ~/.local/state/hokkaido_sapporo/shell-state.json
Singleton {
  id: root
  property var values: ({})

  function get(key, fallback) { return values[key] === undefined ? fallback : values[key] }
  function set(key, value) {
    var v = Object.assign({}, values); v[key] = value; values = v
    file.setText(JSON.stringify(values, null, 2) + "\n")
  }

  property FileView file: FileView {
    path: Paths.state + "/shell-state.json"
    blockLoading: true
    printErrors: false
    atomicWrites: true
    onLoaded: { try { root.values = JSON.parse(text()) } catch (e) { root.values = {} } }
  }
  Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Paths.state])
}
