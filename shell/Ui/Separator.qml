import QtQuick
import qs.Commons

Rectangle {
  property bool vertical: false
  implicitWidth: vertical ? 1 : 100
  implicitHeight: vertical ? 100 : 1
  color: Util.alpha(Theme.foreground, 0.12)
}
