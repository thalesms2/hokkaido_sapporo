pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Áudio (PipeWire): saída e entrada padrão, volume, mudo, troca de dispositivo.
Singleton {
  id: root

  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNode source: Pipewire.defaultAudioSource
  readonly property bool ready: !!(sink && sink.ready && sink.audio)

  readonly property real volume: ready ? sink.audio.volume : 0
  readonly property bool muted: ready ? sink.audio.muted : true
  readonly property real micVolume: source && source.ready && source.audio ? source.audio.volume : 0
  readonly property bool micMuted: source && source.ready && source.audio ? source.audio.muted : true

  // dispositivos (sem streams de apps)
  function mediaClass(n) { return n && n.properties ? String(n.properties["media.class"] || "") : "" }
  readonly property var sinks: Pipewire.nodes.values.filter(n => !n.isStream && mediaClass(n) === "Audio/Sink")
  readonly property var sources: Pipewire.nodes.values.filter(n => !n.isStream && mediaClass(n) === "Audio/Source")

  // mantém as propriedades de áudio dos nós vinculadas
  PwObjectTracker { objects: [root.sink, root.source].concat(root.sinks).concat(root.sources) }

  readonly property real maxVolume: 1.5

  function setVolume(v) { if (ready) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(maxVolume, v)) } }
  function step(delta) { setVolume(volume + delta) }
  function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted }
  function setMicVolume(v) { if (source && source.audio) { source.audio.muted = false; source.audio.volume = Math.max(0, Math.min(1, v)) } }
  function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted }
  function setSink(node) { Pipewire.preferredDefaultAudioSink = node }
  function setSource(node) { Pipewire.preferredDefaultAudioSource = node }

  function label(node) { return node ? (node.description || node.nickname || node.name) : "" }

  function icon(v, m) {
    if (m) return "󰝟"
    if (v <= 0.01) return "󰕿"
    if (v < 0.5) return "󰖀"
    return "󰕾"
  }
}
