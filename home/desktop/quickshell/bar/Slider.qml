import QtQuick

// Thick pill slider with the icon inside the filled part. Clicking the
// icon emits iconClicked (mute etc.), dragging elsewhere sets the value.
Item {
  id: root
  property real value: 0            // 0..1
  property string icon
  property bool dimmed: false       // e.g. muted
  property real step: 0.05
  readonly property real shown: drag.pressed ? drag.dragValue : value
  signal moved(real v)
  signal iconClicked()

  implicitHeight: 40

  Rectangle {
    id: track
    anchors.fill: parent
    radius: height / 2
    color: Theme.surfaceContainerHighest
  }
  Rectangle {
    id: fill
    height: parent.height
    radius: height / 2
    width: Math.max(height, root.shown * root.width)
    color: root.dimmed ? Theme.surfaceVariant : Theme.primary
    Behavior on width { enabled: !drag.pressed; Anim { duration: Theme.durEffects } }
    Behavior on color { CAnim {} }
  }
  Icon {
    id: icon
    x: 0
    width: root.height
    height: root.height
    name: root.icon
    filled: !root.dimmed
    color: root.dimmed ? Theme.text : Theme.primaryInk
  }
  StyledText {
    anchors.right: parent.right
    anchors.rightMargin: 14
    anchors.verticalCenter: parent.verticalCenter
    text: Math.round(root.shown * 100) + "%"
    color: fill.width > root.width - 50 ? Theme.primaryInk : Theme.subtext
    font.pixelSize: Theme.fontSizeSmall
  }
  MouseArea {
    id: drag
    anchors.fill: parent
    anchors.leftMargin: root.height
    preventStealing: true
    cursorShape: Qt.PointingHandCursor
    property real dragValue: 0
    function update(mx) {
      dragValue = Math.max(0, Math.min(1, (mx + root.height) / root.width));
      root.moved(dragValue);
    }
    onPressed: m => update(m.x)
    onPositionChanged: m => { if (pressed) update(m.x); }
  }
  MouseArea {
    width: root.height
    height: root.height
    cursorShape: Qt.PointingHandCursor
    onClicked: root.iconClicked()
  }
  WheelArea {
    onScrolled: s => root.moved(Math.max(0, Math.min(1, root.value + s * root.step)))
  }
}
