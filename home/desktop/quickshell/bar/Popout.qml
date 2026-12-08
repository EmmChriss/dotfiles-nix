import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

// Popup card under a bar module. A layer-shell window (as DMS does) rather than
// an xdg popup, because popups of a layer surface never get keyboard focus.
// The surface is a fixed tall size, input-masked to the card, and sits below
// every exclusive zone (exclusiveZone 0). Scales/fades with the M3 curves;
// closes on outside click (focus grab) or Escape.
PanelWindow {
  id: root
  // the bar module this popup belongs to: open while its popup name is the bar's
  // openPopup, positioned under it
  required property Pill pill
  readonly property var bar: pill.bar
  readonly property Item anchorItem: pill
  readonly property bool open: bar.openPopup === pill.popup
  property int contentWidth: 360
  default property alias content: body.data
  signal dismissed()
  onDismissed: bar.openPopup = ""

  readonly property int pad: 14
  readonly property int shadow: 18
  readonly property real targetHeight: body.implicitHeight + pad * 2

  screen: bar.screen
  anchors { top: true; left: true }
  exclusionMode: ExclusionMode.Normal
  exclusiveZone: 0
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.namespace: "quickshell-popout"
  // constant: changing keyboard interactivity while shown drops the focus grab
  // (clicking a row that opened the password field closed the popup)
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  color: "transparent"
  implicitWidth: contentWidth + shadow * 2
  implicitHeight: (bar.screen?.height ?? 1080) - 4 * Theme.barHeight
  mask: Region { item: card }
  visible: false

  // center under the module, kept on screen
  function reposition() {
    const p = anchorItem.mapToItem(null, 0, 0);
    const x = p.x + anchorItem.width / 2 - implicitWidth / 2;
    margins.left = Math.round(Math.max(0, Math.min(bar.width - implicitWidth, x)));
  }
  onOpenChanged: if (open) { reposition(); visible = true; }

  HyprlandFocusGrab {
    active: root.open
    windows: [root, root.bar]
    onCleared: root.dismissed()
  }

  FloatingCard {
    id: card
    x: root.shadow
    y: Theme.gap
    width: root.contentWidth
    height: root.targetHeight
    radius: Theme.popoutRadius
    clipContent: true
    shown: root.open
    onHidden: root.visible = false
    transformOrigin: Item.Top
    focus: true
    Keys.onEscapePressed: root.dismissed()

    Behavior on height { Anim { duration: 220; easing.bezierCurve: Theme.curveDecel } }

    Column {
      id: body
      x: root.pad
      y: root.pad
      width: parent.width - root.pad * 2
      spacing: 10
    }
  }
}
