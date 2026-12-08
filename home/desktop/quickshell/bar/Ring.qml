import QtQuick
import QtQuick.Shapes

// Small round gauge: arc filled to `value` (0..1) in `color` over a track, with
// `text` in the middle.
Item {
  id: root
  property real value: 0
  property color color: Theme.primary
  property string text: `${Math.round(value * 100)}`
  property int size: 30
  property real thickness: 3

  implicitWidth: size
  implicitHeight: size

  property real shown: Math.max(0, Math.min(1, value))
  Behavior on shown { Anim { duration: Theme.durEffects; easing.bezierCurve: Theme.curveDecel } }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Theme.surfaceContainerHighest
      strokeWidth: root.thickness
      fillColor: "transparent"
      PathAngleArc {
        centerX: root.size / 2; centerY: root.size / 2
        radiusX: (root.size - root.thickness) / 2; radiusY: radiusX
        startAngle: 0; sweepAngle: 360
      }
    }
    ShapePath {
      strokeColor: root.color
      strokeWidth: root.thickness
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: root.size / 2; centerY: root.size / 2
        radiusX: (root.size - root.thickness) / 2; radiusY: radiusX
        startAngle: -90; sweepAngle: 360 * root.shown
      }
    }
  }

  StyledText {
    anchors.centerIn: parent
    text: root.text
    font.pixelSize: 9
    font.bold: true
  }
}
