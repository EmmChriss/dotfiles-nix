import QtQuick

// Thin read-only meter (Slider is the interactive one).
Rectangle {
  id: root
  property real value: 0             // 0..1, clamped
  property color fillColor: Theme.primary
  property bool animated: false

  implicitHeight: 6
  radius: height / 2
  color: Theme.surfaceContainerHighest

  Rectangle {
    height: parent.height
    radius: parent.radius
    width: parent.width * Math.max(0, Math.min(1, root.value))
    color: root.fillColor
    Behavior on width { enabled: root.animated; Anim { duration: Theme.durEffects; easing.bezierCurve: Theme.curveDecel } }
    Behavior on color { CAnim {} }
  }
}
