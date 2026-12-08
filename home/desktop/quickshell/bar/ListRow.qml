import QtQuick
import QtQuick.Layouts

Rectangle {
  id: root
  property string icon
  property string text
  property string detail
  property string trailingIcon
  property bool selected: false
  property bool danger: false
  // extra controls at the right end, above the row's own click area
  property alias trailing: trail.data
  signal clicked()

  width: parent ? parent.width : 0
  implicitHeight: 40
  radius: 12
  color: root.danger ? Theme.alpha(Theme.error, mouse.containsMouse ? 0.25 : 0.15)
       : root.selected ? Theme.alpha(Theme.primary, mouse.containsMouse ? 0.24 : 0.16)
       : mouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
  Behavior on color { CAnim {} }

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: 12
    anchors.rightMargin: 12 + (trail.implicitWidth > 0 ? trail.implicitWidth + 8 : 0)
    spacing: 12
    Icon {
      visible: root.icon !== ""
      name: root.icon
      filled: root.selected
      color: root.danger ? Theme.error : root.selected ? Theme.primary : Theme.text
    }
    StyledText {
      Layout.fillWidth: true
      text: root.text
      elide: Text.ElideRight
      color: root.danger ? Theme.error : Theme.text
      font.bold: root.selected
    }
    StyledText { visible: root.detail !== ""; text: root.detail; color: Theme.subtext; font.pixelSize: Theme.fontSizeSmall }
    Icon { visible: root.trailingIcon !== ""; name: root.trailingIcon; size: 16; color: Theme.subtext }
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
  Row {
    id: trail
    anchors.right: parent.right
    anchors.rightMargin: 6
    anchors.verticalCenter: parent.verticalCenter
    spacing: 4
  }
}
