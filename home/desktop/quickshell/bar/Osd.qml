import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// On-screen indicator for volume, mic and brightness changes, bottom center of
// the focused monitor (one instance, it follows focus). Reacts to the state
// itself (Pipewire, the `bl` cache file), so keybinds, scripts and other apps
// all trigger it. Quiet while the focused bar's audio popup is open (its
// sliders already show the values) and for a moment after startup (initial
// values arriving look like changes).
PanelWindow {
  id: root
  required property var bars

  readonly property var focusedBar: bars.find(b => b.monitor === Hyprland.focusedMonitor) ?? null
  property string kind: "volume"
  property bool ready: false
  property bool shown: false

  readonly property var source: ({
    volume: { icon: Audio.icon, value: Audio.volume, muted: Audio.muted },
    mic: { icon: Audio.micIcon, value: Audio.micVolume, muted: Audio.micMuted },
    brightness: { icon: Sys.backlightIcon, value: Sys.backlight / 100, muted: false },
  })[kind]

  readonly property int shadow: 18
  readonly property int cardWidth: 280
  readonly property int cardHeight: 52

  function show(k: string) {
    if (!ready || !focusedBar || focusedBar.openPopup === "audio") return;
    kind = k;
    shown = true;
    visible = true;
    hideTimer.restart();
  }

  Timer { running: true; interval: 1500; onTriggered: root.ready = true }
  Timer { id: hideTimer; interval: 1500; onTriggered: root.shown = false }

  Connections {
    target: Audio
    function onVolumeChanged() { root.show("volume"); }
    function onMutedChanged() { root.show("volume"); }
    function onMicVolumeChanged() { root.show("mic"); }
    function onMicMutedChanged() { root.show("mic"); }
  }
  Connections {
    target: Sys
    function onBacklightWritten() { root.show("brightness"); }
  }

  screen: focusedBar?.screen ?? null
  anchors.bottom: true
  margins.bottom: 64
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "quickshell-osd"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  color: "transparent"
  implicitWidth: cardWidth + shadow * 2
  implicitHeight: cardHeight + shadow * 2
  mask: Region {}   // click-through
  visible: false

  FloatingCard {
    x: root.shadow
    y: root.shadow
    width: root.cardWidth
    height: root.cardHeight
    radius: height / 2
    shown: root.shown
    onHidden: root.visible = false

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 18
      anchors.rightMargin: 18
      spacing: 14

      Icon {
        name: root.source.icon
        size: 22
        filled: !root.source.muted
        color: root.source.muted ? Theme.subtext : Theme.text
      }
      ProgressBar {
        Layout.fillWidth: true
        value: root.source.value
        fillColor: root.source.muted ? Theme.outline : Theme.primary
        animated: true
      }
      FixedText {
        horizontalAlignment: Text.AlignRight
        sample: "Muted"   // wider than "100%"
        text: root.source.muted ? "Muted" : `${Math.round(root.source.value * 100)}%`
        color: root.source.muted ? Theme.subtext : Theme.text
      }
    }
  }
}
