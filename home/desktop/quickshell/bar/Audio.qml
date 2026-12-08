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
  readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
  // WirePlumber puts a virtual bluez_input.<addr> source (a loopback, same name as
  // the headset, priority above the built-in mic) in front of each headset's mic.
  // With profile autoswitch on, recording from it switches the headset to HFP, so
  // it's the mic to use. With autoswitch off it's silent outside the headset
  // profile: then it's hidden and the headset switch picks the real mic instead.
  property bool btAutoswitch: true
  readonly property var sources: Pipewire.nodes.values
    .filter(n => !n.isSink && !n.isStream && n.audio && (btAutoswitch || !n.properties?.["node.link-group"]))
  Process {
    id: autoswitchProc
    running: true
    command: ["wpctl", "settings", "bluetooth.autoswitch-to-headset-profile"]
    stdout: StdioCollector { onStreamFinished: root.btAutoswitch = !/Value:\s*false/.test(text) }
  }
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
  // --- bluetooth headset profiles (Quickshell exposes nodes, not devices/profiles) ---
  // BlueZ address -> { id (PipeWire device), headset, a2dp (best profile index or
  // -1), inHeadset (current profile is a headset one) }
  property var btCards: ({})
  function btCard(address: string): var { return btCards[(address ?? "").toUpperCase()] ?? null; }
  // headset = HSP/HFP (has a mic, low quality), otherwise the best A2DP profile.
  // With autoswitch off the mic follows: the headset's real mic becomes the
  // default (unmuted) once the profile has created it, and switching back restores
  // the previous mic (the virtual source would be the default, and silent in A2DP).
  property string _headsetMicFor: ""   // card id whose mic should become default when it appears
  property var _micBeforeHeadset: null
  function _isBtSource(n): bool { return n?.properties?.["device.api"] === "bluez5" || String(n?.properties?.["node.name"] ?? "").startsWith("bluez_"); }
  function setHeadsetProfile(address: string, on: bool) {
    const c = btCard(address);
    const index = c ? (on ? c.headset : c.a2dp) : -1;
    if (index < 0) return;
    // with autoswitch on, the virtual source follows the profile by itself
    if (!btAutoswitch && on) {
      if (!_isBtSource(source)) _micBeforeHeadset = source;
      _headsetMicFor = String(c.id);
      _adoptHeadsetMic();
    } else if (!btAutoswitch) {
      _headsetMicFor = "";
      const back = sources.includes(_micBeforeHeadset) ? _micBeforeHeadset : sources.find(n => !_isBtSource(n));
      if (back) setSource(back);
    }
    Quickshell.execDetached(["wpctl", "set-profile", String(c.id), String(index)]);
  }
  function _adoptHeadsetMic() {
    const mic = sources.find(n => String(n.properties?.["device.id"] ?? "") === _headsetMicFor);
    if (!_headsetMicFor || !mic) return;
    _headsetMicFor = "";
    setSource(mic);
    if (mic.audio) mic.audio.muted = false;
  }
  onSourcesChanged: _adoptHeadsetMic()
  Process {
    id: btProc
    running: true
    command: ["pw-dump"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const best = (ps, prefix) => ps.filter(p => p.name.startsWith(prefix) && p.available !== "no")
            .reduce((a, p) => !a || p.priority > a.priority ? p : a, null)?.index ?? -1;
          const out = {};
          for (const o of JSON.parse(text)) {
            const props = o.info?.props ?? {};
            if (o.type !== "PipeWire:Interface:Device" || props["device.api"] !== "bluez5") continue;
            const ps = o.info.params?.EnumProfile ?? [];
            const current = (o.info.params?.Profile ?? [])[0]?.name ?? "";
            out[String(props["api.bluez5.address"] ?? "").toUpperCase()] = {
              id: o.id, headset: best(ps, "headset-head-unit"), a2dp: best(ps, "a2dp"),
              inHeadset: current.startsWith("headset-head-unit"),
            };
          }
          root.btCards = out;
        } catch (e) {}
      }
    }
  }

  // pw-mon events: the sink's device changed (routes change on plug/unplug without
  // any node property changing; also on hardware volume steps) -> re-read its
  // output kind; a Bluetooth device added / changed (profile) / removed -> re-read
  // the headset profiles. Debounced, then one pw-dump each.
  property string _evKind: ""
  property string _evId: ""
  property bool _sinkDirty: false
  property bool _btDirty: false
  function _isBtDevice(id: string): bool {
    return Object.values(btCards).some(c => String(c.id) === id);
  }
  EventStream {
    command: ["pw-mon", "-N", "-a", "-o"]
    accept: line => {
      const head = line.match(/^(added|changed|removed):$/);
      if (head) { root._evKind = head[1]; root._evId = ""; return false; }
      const id = line.match(/^\tid: (\d+)$/);
      if (id) {
        root._evId = id[1];
        // removed blocks carry no type line
        if (root._evKind === "removed" && root._isBtDevice(root._evId)) return root._btDirty = true;
        return false;
      }
      if (!line.includes("type: PipeWire:Interface:Device")) return false;
      if (root._evKind === "changed" && root._evId === root.deviceId) root._sinkDirty = true;
      if (root._evKind === "added" || root._isBtDevice(root._evId)) root._btDirty = true;
      return root._sinkDirty || root._btDirty;
    }
    onFired: {
      if (root._sinkDirty && root.deviceId !== "") kindProc.running = true;
      if (root._btDirty) { btProc.running = true; autoswitchProc.running = true; }
      root._sinkDirty = root._btDirty = false;
    }
  }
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
  function setSource(node) { Pipewire.preferredDefaultAudioSource = node; }
  function sourceIcon(node): string {
    return node?.properties?.["device.api"] === "bluez5" ? "headset_mic" : "mic";
  }
}
