import QtQuick
import QtQuick.Layouts

// A bar widget group: rounded container with hover/pressed/active states.
// Content is a RowLayout, so children are vertically centered; the row sits
// on whole pixels to keep text crisp.
Item {
  id: root
  property bool active: false
  property int padding: 10
  property alias spacing: row.spacing
  property alias hovered: mouse.containsMouse
  default property alias content: row.data
  signal clicked(var mouse)
  signal scrolled(int step)

  implicitWidth: Math.round(row.implicitWidth + padding * 2)
  implicitHeight: Theme.pillHeight

  scale: mouse.pressed ? 0.95 : 1
  Behavior on scale { Anim { duration: Theme.durEffects } }

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.active ? Theme.primaryContainer
         : mouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
    Behavior on color { CAnim {} }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    anchors.topMargin: -Theme.edgeReach
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    property real acc: 0
    onClicked: m => root.clicked(m)
    onWheel: w => {
      acc += w.angleDelta.y;
      while (Math.abs(acc) >= 120) {
        root.scrolled(acc > 0 ? 1 : -1);
        acc -= acc > 0 ? 120 : -120;
      }
    }
  }

  RowLayout {
    id: row
    x: Math.round((root.width - implicitWidth) / 2)
    y: Math.round((root.height - implicitHeight) / 2)
    spacing: Theme.spacing
  }
}
