// Seletor do histórico do clipboard.
// Lê ~/.local/state/hokkaido_sapporo/clipboard/history.json (gravado por `hsapporo clipboard watch`)
// e executa as ações via `hsapporo clipboard <ação> <índice>`.
//
// Teclas: digitar filtra · ↑/↓ (ou Ctrl+K/J) navega · Enter cola · Ctrl+Enter só copia
//         Ctrl+O abre · Delete remove · Esc fecha
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import qs.Commons

Scope {
  id: root

  property bool open: false
  property var history: []
  property var rows: []
  property string filterText: ""
  property int maxRows: 50

  readonly property string bin: Paths.bin
  readonly property string stateHome: Paths.stateHome
  readonly property string historyPath: stateHome + "/hokkaido_sapporo/clipboard/history.json"

  // cores do tema do sistema
  QtObject {
    id: theme
    property color backdrop: Theme.scrim
    property color background: Theme.background
    property color surface: Theme.lighterBackground
    property color selection: Theme.selection
    property color foreground: Theme.foreground
    property color muted: Theme.darkForeground
    property color accent: Theme.accent
    property string font: Style.font
  }

  function parse(raw) {
    try {
      const data = JSON.parse(raw || "[]")
      root.history = Array.isArray(data) ? data : []
    } catch (e) {
      root.history = []
    }
    root.refilter()
  }

  function refilter() {
    const needle = root.filterText.toLowerCase()
    const out = []
    for (let i = 0; i < root.history.length && out.length < root.maxRows; i++) {
      const e = root.history[i]
      if (!e || (e.type !== "text" && e.type !== "image")) continue
      if (needle.length > 0) {
        const hay = e.type === "text" ? String(e.text) : ("imagem " + String(e.mime || ""))
        if (hay.toLowerCase().indexOf(needle) < 0) continue
      }
      out.push({ index: i, type: e.type, text: e.text || "", path: e.path || "", mime: e.mime || "", time: e.time || "" })
    }
    root.rows = out
    list.currentIndex = out.length > 0 ? 0 : -1
  }

  function toggle() {
    if (root.open) { root.close(); return }
    historyFile.reload()
    root.filterText = ""
    search.text = ""
    root.open = true
  }

  function close() { root.open = false }

  function act(action) {
    if (list.currentIndex < 0 || list.currentIndex >= root.rows.length) return
    const idx = String(root.rows[list.currentIndex].index)
    if (action === "paste" || action === "copy" || action === "open") root.close()
    Quickshell.execDetached([root.bin, "clipboard", action, idx])
  }

  FileView {
    id: historyFile
    path: root.historyPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.parse(text())
    onLoadFailed: root.parse("[]")
  }

  ShellIpc {
    target: "clipboard"
    function toggle(): void { root.toggle() }
    function show(): void { if (!root.open) root.toggle() }
    function hide(): void { root.close() }
  }

  PanelWindow {
    id: window
    visible: root.open
    color: "transparent"
    screen: {
      const name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
      for (const s of Quickshell.screens) if (s.name === name) return s
      return Quickshell.screens[0]
    }
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hokkaido_sapporo-clipboard"
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onVisibleChanged: if (visible) search.forceActiveFocus()

    // Clique fora fecha
    MouseArea {
      anchors.fill: parent
      onClicked: root.close()
      Rectangle { anchors.fill: parent; color: theme.backdrop }
    }

    Rectangle {
      id: card
      width: Math.min(720, window.width - 80)
      height: Math.min(560, window.height - 120)
      anchors.centerIn: parent
      radius: 10
      color: theme.background
      border.color: theme.accent
      border.width: 2

      MouseArea { anchors.fill: parent } // impede que o clique dentro feche

      Column {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        Rectangle {
          width: parent.width
          height: 40
          radius: 6
          color: theme.surface

          TextInput {
            id: search
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            verticalAlignment: TextInput.AlignVCenter
            color: theme.foreground
            selectionColor: theme.selection
            font.family: theme.font
            font.pixelSize: 15
            clip: true
            focus: true
            onTextChanged: { root.filterText = text; root.refilter() }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              visible: search.text.length === 0
              text: "  Buscar no clipboard…"
              color: theme.muted
              font: search.font
            }

            Keys.onPressed: event => {
              const ctrl = event.modifiers & Qt.ControlModifier
              if (event.key === Qt.Key_Escape) { root.close(); event.accepted = true }
              else if (event.key === Qt.Key_Down || (ctrl && event.key === Qt.Key_J)) { list.incrementCurrentIndex(); event.accepted = true }
              else if (event.key === Qt.Key_Up || (ctrl && event.key === Qt.Key_K)) { list.decrementCurrentIndex(); event.accepted = true }
              else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.act(ctrl ? "copy" : "paste"); event.accepted = true }
              else if (ctrl && event.key === Qt.Key_O) { root.act("open"); event.accepted = true }
              else if (event.key === Qt.Key_Delete) { root.act("delete"); event.accepted = true }
            }
          }
        }

        ListView {
          id: list
          width: parent.width
          height: parent.height - 40 - 10 - footer.height - 10
          clip: true
          spacing: 4
          model: root.rows
          boundsBehavior: Flickable.StopAtBounds
          highlightMoveDuration: 0

          delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            width: ListView.view.width
            height: modelData.type === "image" ? 96 : 52
            radius: 6
            color: ListView.isCurrentItem ? theme.selection : "transparent"
            border.width: ListView.isCurrentItem ? 1 : 0
            border.color: theme.accent

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              onEntered: list.currentIndex = row.index
              onClicked: { list.currentIndex = row.index; root.act("paste") }
            }

            Text {
              visible: row.modelData.type === "text"
              anchors.fill: parent
              anchors.margins: 10
              text: row.modelData.text.replace(/\s+/g, " ").trim()
              color: theme.foreground
              font.family: theme.font
              font.pixelSize: 13
              elide: Text.ElideRight
              wrapMode: Text.WrapAnywhere
              maximumLineCount: 2
              verticalAlignment: Text.AlignVCenter
            }

            Row {
              visible: row.modelData.type === "image"
              anchors.fill: parent
              anchors.margins: 8
              spacing: 12

              Image {
                height: parent.height
                width: 140
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                sourceSize.height: 160
                source: row.modelData.type === "image" ? "file://" + row.modelData.path : ""
              }
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Imagem · " + row.modelData.mime
                color: theme.muted
                font.family: theme.font
                font.pixelSize: 13
              }
            }
          }

          Text {
            anchors.centerIn: parent
            visible: root.rows.length === 0
            text: root.history.length === 0 ? "Histórico vazio" : "Nada encontrado para \"" + root.filterText + "\""
            color: theme.muted
            font.family: theme.font
            font.pixelSize: 14
          }
        }

        Text {
          id: footer
          width: parent.width
          text: "Enter colar · Ctrl+Enter copiar · Ctrl+O abrir · Del remover · Esc fechar"
          color: theme.muted
          font.family: theme.font
          font.pixelSize: 11
          horizontalAlignment: Text.AlignHCenter
        }
      }
    }
  }
}
