import QtQuick

// Material 3 switch.
Item {
  id: root
  property bool checked: false
  signal toggled()

  implicitWidth: 52
  implicitHeight: 32

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.checked ? Theme.primary : Theme.surfaceContainerHighest
    border.width: root.checked ? 0 : 2
    border.color: Theme.outline
    Behavior on color { CAnim {} }
  }
  Rectangle {
    id: thumb
    readonly property int size: mouse.pressed ? 28 : root.checked ? 24 : 16
    width: size
    height: size
    radius: size / 2
    anchors.verticalCenter: parent.verticalCenter
    x: root.checked ? root.width - size - (root.height - size) / 2 : (root.height - size) / 2
    color: root.checked ? Theme.primaryInk : Theme.outline
    Behavior on x { Anim { easing.bezierCurve: Theme.curveSpatial } }
    Behavior on width { Anim { duration: Theme.durEffects } }
    Behavior on height { Anim { duration: Theme.durEffects } }
    Behavior on color { CAnim {} }
    Icon {
      anchors.centerIn: parent
      name: "check"
      size: 16
      color: Theme.primary
      opacity: root.checked ? 1 : 0
      Behavior on opacity { Anim { duration: Theme.durEffects } }
    }
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled()
  }
}
