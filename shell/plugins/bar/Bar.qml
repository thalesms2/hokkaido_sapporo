import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import qs.services
import "widgets"
import "panels"

// A barra de um monitor + os painéis que abrem dela.
Scope {
  id: bar
  property var screen
  property string openPanel: ""
  property real panelX: 0
  readonly property var hidden: Config.list("bar.hide")
  function shown(id) { return hidden.indexOf(id) < 0 }

  // abre/fecha um painel alinhado ao widget (x < 0: alinha à direita)
  function toggle(name, x) {
    if (openPanel === name) { openPanel = ""; return }
    panelX = x >= 0 ? x : (window.width - 180)
    openPanel = name
  }
  function close() { openPanel = "" }
  function centerOf(item) { return item.mapToItem(null, item.width / 2, 0).x }

  PanelWindow {
    id: window
    screen: bar.screen
    anchors { top: true; left: true; right: true }
    implicitHeight: Style.barHeight
    color: Util.alpha(Theme.background, 0.94)
    WlrLayershell.namespace: "hokkaido_sapporo-bar"
    WlrLayershell.layer: WlrLayer.Top

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Util.alpha(Theme.accent, 0.35) }

    Row {
      id: left
      anchors.left: parent.left
      anchors.leftMargin: Style.spacingSmall
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.spacing
      Workspaces { screen: bar.screen }
      ActiveWindow { screen: bar.screen; maxWidth: Math.max(0, center.x - left.x - Style.spacingLarge * 3 - 160) }
    }

    Row {
      id: center
      anchors.centerIn: parent
      Clock { id: clock; onClicked: bar.toggle("clock", bar.centerOf(clock)) }
    }

    Row {
      id: right
      anchors.right: parent.right
      anchors.rightMargin: Style.spacingSmall
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2
      RecordingWidget {}
      ReminderWidget { id: rem; visible: bar.shown("reminders") && Reminders.count > 0; onClicked: bar.toggle("reminders", bar.centerOf(rem)) }
      ToggleIndicators { visible: bar.shown("toggles") }
      UpdatesWidget { visible: bar.shown("updates") && Updates.count > 0 }
      Tray { visible: bar.shown("tray"); barWindow: window }
      KeyboardLayoutWidget { visible: bar.shown("keyboard") }
      Microphone { id: mic; visible: bar.shown("microphone") && mic.available }
      Volume { id: vol; visible: bar.shown("volume"); onClicked: m => m.button === Qt.MiddleButton ? Audio.toggleMute() : bar.toggle("audio", bar.centerOf(vol)) }
      BrightnessWidget { id: bri; screen: bar.screen; visible: bar.shown("brightness") && available; onClicked: bar.toggle("monitors", bar.centerOf(bri)) }
      NetworkWidget { id: net; visible: bar.shown("network"); onClicked: bar.toggle("network", bar.centerOf(net)) }
      NotificationsWidget { id: bell; visible: bar.shown("notifications") && Notifications.enabled; onClicked: m => m.button === Qt.MiddleButton ? Notifications.setDnd(!Notifications.dnd) : bar.toggle("notifications", bar.centerOf(bell)) }
      PowerWidget { id: pow; onClicked: bar.toggle("power", bar.centerOf(pow)) }
    }
  }

  AudioPanel { screen: bar.screen; open: bar.openPanel === "audio"; anchorX: bar.panelX; onCloseRequested: bar.close() }
  NetworkPanel { screen: bar.screen; open: bar.openPanel === "network"; anchorX: bar.panelX; onCloseRequested: bar.close() }
  ClockPanel { screen: bar.screen; open: bar.openPanel === "clock"; anchorX: bar.panelX; onCloseRequested: bar.close() }
  PowerPanel { screen: bar.screen; open: bar.openPanel === "power"; anchorX: bar.panelX; onCloseRequested: bar.close() }
  NotificationsPanel { screen: bar.screen; open: bar.openPanel === "notifications"; anchorX: bar.panelX; onCloseRequested: bar.close() }
  RemindersPanel { screen: bar.screen; open: bar.openPanel === "reminders"; anchorX: bar.panelX; onCloseRequested: bar.close() }
  MonitorsPanel { screen: bar.screen; open: bar.openPanel === "monitors"; anchorX: bar.panelX; onCloseRequested: bar.close() }
}
