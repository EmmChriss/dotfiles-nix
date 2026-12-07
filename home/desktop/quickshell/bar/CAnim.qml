import QtQuick

ColorAnimation {
  duration: Theme.durEffects
  easing.type: Easing.BezierSpline
  easing.bezierCurve: Theme.curveEffects
}
