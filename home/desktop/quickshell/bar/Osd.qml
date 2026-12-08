import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// On-screen indicator for volume, mic and brightness changes, bottom center of
// the focused monitor. Reacts to the state itself (Pipewire, the `bl` cache
// file), so keybinds, scripts and other apps all trigger it. Quiet while the
// audio popup is open (its sliders already show the values) and for a moment
// after startup (initial values arriving look like changes).
PanelWindow {
  id: root
  required property var bar

  property string kind: "volume"   // volume | mic | brightness
  readonly property bool active: Hyprland.focusedMonitor === bar.monitor && bar.openPopup !== "audio"
  property bool ready: false
  property bool shown: false

  readonly property int shadow: 18
  readonly property int cardWidth: 280
  readonly property int cardHeight: 52

  readonly property string icon: kind === "brightness" ? Sys.backlightIcon
    : kind === "mic" ? Audio.micIcon : Audio.icon
  readonly property real value: kind === "brightness" ? Sys.backlight / 100
    : kind === "mic" ? Audio.micVolume : Audio.volume
  readonly property bool muted: kind === "mic" ? Audio.micMuted : kind === "volume" ? Audio.muted : false

  function show(k: string) {
    if (!ready || !active) return;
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

  screen: bar.screen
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

  Rectangle {
    id: card
    x: root.shadow
    y: root.shadow
    width: root.cardWidth
    height: root.cardHeight
    radius: height / 2
    color: Theme.surfaceContainer
    border.color: Theme.alpha(Theme.outline, 0.15)
    border.width: 1

    opacity: root.shown ? 1 : 0
    scale: root.shown ? 1 : 0.92
    Behavior on opacity {
      Anim {
        duration: root.shown ? Theme.durEnter : Theme.durExit
        easing.bezierCurve: root.shown ? Theme.curveDecel : Theme.curveAccel
      }
    }
    Behavior on scale {
      Anim {
        duration: root.shown ? Theme.durEnter : Theme.durExit
        easing.bezierCurve: root.shown ? Theme.curveDecel : Theme.curveAccel
      }
    }
    onOpacityChanged: if (opacity === 0 && !root.shown) root.visible = false

    layer.enabled: true
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: "black"
      shadowOpacity: 0.45
      shadowBlur: 0.8
      shadowVerticalOffset: 4
      blurMax: 24
    }

    Row {
      anchors.verticalCenter: parent.verticalCenter
      x: 18
      spacing: 14

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: 22
        filled: !root.muted
        color: root.muted ? Theme.subtext : Theme.text
      }

      Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: root.cardWidth - 18 * 2 - 22 - pct.width - 14 * 2
        height: 6
        radius: 3
        color: Theme.surfaceContainerHighest
        Rectangle {
          height: parent.height
          radius: parent.radius
          width: parent.width * Math.max(0, Math.min(1, root.value))
          color: root.muted ? Theme.outline : Theme.primary
          Behavior on width { Anim { duration: Theme.durEffects; easing.bezierCurve: Theme.curveDecel } }
          Behavior on color { CAnim {} }
        }
      }

      FixedText {
        id: pct
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        sample: "Muted"   // wider than "100%"
        text: root.muted ? "Muted" : `${Math.round(root.value * 100)}%`
        color: root.muted ? Theme.subtext : Theme.text
      }
    }
  }
}
