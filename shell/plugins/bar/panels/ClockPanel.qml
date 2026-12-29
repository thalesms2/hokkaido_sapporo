import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import qs.Ui

// Calendário do mês + mídia em reprodução (MPRIS).
BarPopup {
  id: root
  namespace: "hokkaido_sapporo-clock"
  panelWidth: 320

  readonly property var loc: Qt.locale("pt_BR")
  property date shown: new Date()
  onOpenChanged: if (open) shown = new Date()

  SystemClock { id: clock; precision: SystemClock.Seconds }

  function cells() {
    var y = shown.getFullYear(), m = shown.getMonth()
    var first = new Date(y, m, 1)
    var offset = first.getDay()                 // domingo = 0
    var days = new Date(y, m + 1, 0).getDate()
    var today = new Date()
    var out = []
    for (var i = 0; i < 42; i++) {
      var d = new Date(y, m, 1 - offset + i)
      out.push({ day: d.getDate(), inMonth: d.getMonth() === m,
                 today: d.toDateString() === today.toDateString() })
    }
    return out
  }

  readonly property var player: {
    var ps = Mpris.players.values
    return ps.find(p => p.isPlaying) || ps[0] || null
  }

  Column {
    width: parent.width
    spacing: Style.spacing

    Column {
      Label { text: root.loc.toString(clock.date, "HH:mm:ss"); font.pixelSize: Style.fontHuge; font.bold: true; color: Theme.accent }
      Label { text: root.loc.toString(clock.date, "dddd, d 'de' MMMM 'de' yyyy"); dim: true }
    }
    Separator { width: parent.width }

    Row {
      width: parent.width
      IconButton { icon: "󰅁"; onClicked: root.shown = new Date(root.shown.getFullYear(), root.shown.getMonth() - 1, 1) }
      Label {
        width: parent.width - Style.controlHeight * 2
        height: Style.controlHeight
        horizontalAlignment: Text.AlignHCenter
        font.bold: true
        text: root.loc.toString(root.shown, "MMMM yyyy")
        MouseArea { anchors.fill: parent; onClicked: root.shown = new Date() }
      }
      IconButton { icon: "󰅂"; onClicked: root.shown = new Date(root.shown.getFullYear(), root.shown.getMonth() + 1, 1) }
    }

    Grid {
      columns: 7
      width: parent.width
      Repeater {
        model: 7
        Label {
          required property int index
          width: parent.width / 7
          horizontalAlignment: Text.AlignHCenter
          text: root.loc.dayName(index, Locale.NarrowFormat).toUpperCase()
          dim: true
          font.pixelSize: Style.fontSmall
        }
      }
      Repeater {
        model: root.cells()
        Rectangle {
          required property var modelData
          width: parent.width / 7
          height: width * 0.8
          radius: Style.radiusSmall
          color: modelData.today ? Theme.accent : "transparent"
          Label {
            anchors.centerIn: parent
            text: parent.modelData.day
            color: parent.modelData.today ? Theme.background : parent.modelData.inMonth ? Theme.foreground : Theme.muted
            font.bold: parent.modelData.today
          }
        }
      }
    }

    Separator { width: parent.width; visible: !!root.player }
    Row {
      visible: !!root.player
      width: parent.width
      spacing: Style.spacing
      Rectangle {
        width: 48; height: 48; radius: Style.radiusSmall; color: Theme.lighterBackground; clip: true
        Image { anchors.fill: parent; source: root.player ? root.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
        Icon { anchors.centerIn: parent; glyph: "󰝚"; visible: !root.player || !root.player.trackArtUrl }
      }
      Column {
        width: parent.width - 48 - Style.spacing
        anchors.verticalCenter: parent.verticalCenter
        Label { width: parent.width; text: root.player ? (root.player.trackTitle || root.player.identity) : ""; font.bold: true }
        Label { width: parent.width; text: root.player ? (root.player.trackArtist || "") : ""; dim: true; font.pixelSize: Style.fontSmall }
        Row {
          IconButton { icon: "󰒮"; size: Style.controlHeight * 0.8; enabled: root.player && root.player.canGoPrevious; onClicked: root.player.previous() }
          IconButton { icon: root.player && root.player.isPlaying ? "󰏤" : "󰐊"; size: Style.controlHeight * 0.8; onClicked: root.player.togglePlaying() }
          IconButton { icon: "󰒭"; size: Style.controlHeight * 0.8; enabled: root.player && root.player.canGoNext; onClicked: root.player.next() }
        }
      }
    }
  }
}
