import QtQuick

Rectangle {
  id: root
  property string icon
  property bool checked: false
  property int size: 36
  signal clicked()

  implicitWidth: size
  implicitHeight: size
  radius: size / 2
  color: checked ? Theme.primary
       : mouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
  Behavior on color { CAnim {} }
  scale: mouse.pressed ? 0.9 : 1
  Behavior on scale { Anim { duration: Theme.durEffects } }

  Icon {
    anchors.centerIn: parent
    name: root.icon
    filled: root.checked
    color: root.checked ? Theme.primaryInk : Theme.text
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
