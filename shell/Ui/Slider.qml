import QtQuick
import qs.Commons

// Controle deslizante 0..1. `moved(valor)` enquanto arrasta, `released(valor)` ao soltar
// (use released para coisas lentas, como brilho por DDC).
Item {
  id: root
  property real value: 0
  property real step: 0.01
  property bool dragging: area.pressed
  signal moved(real value)
  signal released(real value)

  implicitHeight: Style.controlHeight * 0.6
  implicitWidth: 160

  function at(x) { return Util.clamp(Math.round((x / width) / step) * step, 0, 1) }

  Rectangle {
    id: track
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: 6
    radius: 3
    color: Theme.surfaceAlt
    Rectangle { width: parent.width * root.value; height: parent.height; radius: 3; color: Theme.accent }
  }
  Rectangle {
    width: root.height; height: width; radius: width / 2
    anchors.verticalCenter: parent.verticalCenter
    x: (root.width - width) * root.value
    color: Theme.foreground
    border.color: Theme.accent
    border.width: 2
  }
  MouseArea {
    id: area
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onPressed: function(m) { root.value = root.at(m.x); root.moved(root.value) }
    onPositionChanged: function(m) { if (pressed) { root.value = root.at(m.x); root.moved(root.value) } }
    onReleased: root.released(root.value)
    onWheel: function(w) { root.value = Util.clamp(root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05), 0, 1); root.moved(root.value); root.released(root.value) }
  }
}
