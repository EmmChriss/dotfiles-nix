import QtQuick
import QtQuick.Layouts

// A bar widget group: rounded container with hover/pressed/active states.
// The item spans the bar's full height (the rounded background is pill-sized
// and centered), so it's clickable with the cursor pushed against the screen
// edge. Content is a RowLayout, so children are vertically centered; the row
// sits on whole pixels to keep text crisp.
// With `bar` and `popup` set, it toggles that popup on left/right click and
// shows as active while it's open.
Item {
  id: root
  property var bar: null
  property string popup: ""
  property bool active: bar !== null && popup !== "" && bar.openPopup === popup
  property int padding: 10
  property alias spacing: row.spacing
  default property alias content: row.data
  signal clicked(var mouse)
  signal scrolled(int step)

  // content colors: inverted while active
  readonly property color ink: tone(Theme.text)
  function tone(c: color): color { return active ? Theme.primaryInk : c; }

  implicitWidth: Math.round(row.implicitWidth + padding * 2)
  implicitHeight: Theme.barHeight

  scale: mouse.pressed ? 0.95 : 1
  Behavior on scale { Anim { duration: Theme.durEffects } }

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: Theme.pillHeight
    radius: height / 2
    color: root.active ? Theme.primary
         : mouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
    Behavior on color { CAnim {} }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: m => {
      if (root.bar && root.popup && m.button !== Qt.MiddleButton) root.bar.toggle(root.popup);
      root.clicked(m);
    }
  }
  WheelArea { onScrolled: s => root.scrolled(s) }

  RowLayout {
    id: row
    x: Math.round((root.width - implicitWidth) / 2)
    y: Math.round((root.height - implicitHeight) / 2)
    spacing: Theme.spacing
  }
}
