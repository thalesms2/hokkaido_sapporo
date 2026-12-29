import QtQuick
import qs.Commons
import qs.services

// Aparece só durante a gravação de tela. Clique para parar.
BarItem {
  visible: Recorder.recording
  icon: "󰑋"
  text: Recorder.elapsed
  iconColor: Theme.urgent
  textColor: Theme.urgent
  onClicked: Recorder.stop()
  SequentialAnimation on opacity {
    running: Recorder.recording; loops: Animation.Infinite
    NumberAnimation { to: 0.45; duration: 700 } NumberAnimation { to: 1; duration: 700 }
  }
}
