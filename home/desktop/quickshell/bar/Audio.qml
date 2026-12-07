pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Io

Singleton {
  id: root
  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNode source: Pipewire.defaultAudioSource
  readonly property real volume: sink?.audio?.volume ?? 0
  readonly property int percent: Math.round(volume * 100)
  readonly property bool muted: sink?.audio?.muted ?? true
  readonly property real micVolume: source?.audio?.volume ?? 0
  readonly property bool micMuted: source?.audio?.muted ?? true
  readonly property bool bluetooth: sink?.properties?.["device.api"] === "bluez5"
  readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
  // what the sound comes out of, like waybar's format-icons: the active output
  // route's port type (alsa) or the device form factor (bluetooth). Quickshell
  // doesn't expose routes, so the sink's device is read with pw-dump.
  property string outputKind: ""
  readonly property var kindIcons: ({
    headphones: "headphones", headphone: "headphones",
    headset: "headset_mic", "hands-free": "headset_mic", handsfree: "headset_mic",
    phone: "smartphone", portable: "speaker", car: "directions_car",
  })
  readonly property string deviceIcon: kindIcons[outputKind] ?? ""
  readonly property string icon: muted || volume === 0 ? "volume_off"
    : deviceIcon || (volume < 0.34 ? "volume_mute" : volume < 0.67 ? "volume_down" : "volume_up")
  readonly property string deviceId: sink?.properties?.["device.id"] ?? ""
  onDeviceIdChanged: kindProc.running = deviceId !== ""
  Process {
    id: kindProc
    command: ["pw-dump", root.deviceId]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const dev = JSON.parse(text).find(o => o.type === "PipeWire:Interface:Device");
          const info = dev?.info ?? {};
          const route = (info.params?.Route ?? []).find(r => r.direction === "Output");
          const ri = route?.info ?? [];
          const props = {};
          for (let i = 1; i + 1 < ri.length; i += 2) props[ri[i]] = ri[i + 1];
          root.outputKind = (info.props?.["device.form-factor"] || props["port.type"] || "").toLowerCase();
        } catch (e) { root.outputKind = ""; }
      }
    }
  }
  // routes change on plug/unplug without any node property changing
  Timer { interval: 3000; running: root.deviceId !== ""; repeat: true; triggeredOnStart: true; onTriggered: kindProc.running = true }
  readonly property string micIcon: micMuted ? "mic_off" : "mic"

  PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

  function setVolume(v: real) {
    if (!sink?.audio) return;
    sink.audio.muted = false;
    sink.audio.volume = Math.max(0, Math.min(1, v));
  }
  function setMicVolume(v: real) {
    if (!source?.audio) return;
    source.audio.muted = false;
    source.audio.volume = Math.max(0, Math.min(1, v));
  }
  function toggleMute() { if (sink?.audio) sink.audio.muted = !sink.audio.muted; }
  function toggleMic() { if (source?.audio) source.audio.muted = !source.audio.muted; }
  function setSink(node) { Pipewire.preferredDefaultAudioSink = node; }
  function sinkIcon(node): string {
    return node?.properties?.["device.api"] === "bluez5" ? "headphones" : "speaker";
  }
}
