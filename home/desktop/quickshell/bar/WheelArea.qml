import QtQuick

// Scroll-only area that lets clicks fall through to what's underneath.
MouseArea {
  id: root
  signal scrolled(int step)
  anchors.fill: parent
  acceptedButtons: Qt.NoButton
  property real acc: 0
  onWheel: w => {
    acc += w.angleDelta.y;
    while (Math.abs(acc) >= 120) {
      root.scrolled(acc > 0 ? 1 : -1);
      acc -= acc > 0 ? 120 : -120;
    }
  }
}
