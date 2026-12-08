import QtQuick
import QtQuick.Effects

// Elevated surface shared by popups and the OSD: rounded card with a hairline
// border, an analytic shadow (drawn from the shape alone, so content changes
// don't re-blur anything) and the M3 enter/exit fade + scale. `hidden` fires
// once the exit animation has finished.
Item {
  id: root
  property bool shown: false
  property alias radius: surface.radius
  property alias clipContent: surface.clip
  default property alias content: surface.data
  signal hidden()

  opacity: shown ? 1 : 0
  scale: shown ? 1 : 0.92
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
  onOpacityChanged: if (opacity === 0 && !shown) hidden()

  RectangularShadow {
    anchors.fill: surface
    radius: surface.radius
    offset.y: 4
    blur: 20
    color: Qt.rgba(0, 0, 0, 0.45)
  }

  Rectangle {
    id: surface
    anchors.fill: parent
    color: Theme.surfaceContainer
    border.color: Theme.alpha(Theme.outline, 0.15)
    border.width: 1
  }
}
