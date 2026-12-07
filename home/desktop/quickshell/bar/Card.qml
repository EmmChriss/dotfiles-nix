import QtQuick
import QtQuick.Layouts

// Section card: icon + title/subtitle header, optional switch, and a body
// that slides open while `expanded`.
Rectangle {
  id: root
  property string icon
  property string title
  property string subtitle
  property string titleDetail          // shown after the title, e.g. interface name
  property string subtitleDetail       // after the subtitle, never cut off (e.g. IP)
  property bool hasSwitch: false
  property bool checked: false
  property bool expanded: true
  property bool iconClickable: false
  default property alias content: list.data
  signal toggled()
  signal iconClicked()

  width: parent ? parent.width : 0
  implicitHeight: header.height + (expanded && list.implicitHeight > 0 ? list.implicitHeight + 8 : 0) + 16
  radius: Theme.cardRadius
  color: Theme.surfaceContainerHigh
  clip: true

  RowLayout {
    id: header
    x: 8; y: 8
    width: parent.width - 16
    height: 44
    spacing: 12
    Rectangle {
      Layout.preferredWidth: 40
      Layout.preferredHeight: 40
      radius: 20
      color: root.checked ? (iconMouse.containsMouse ? Theme.secondary : Theme.primary)
           : iconMouse.containsMouse ? Theme.surfaceVariant : Theme.surfaceContainerHighest
      Behavior on color { CAnim {} }
      scale: iconMouse.pressed ? 0.9 : 1
      Behavior on scale { Anim { duration: Theme.durEffects } }
      MouseArea {
        id: iconMouse
        anchors.fill: parent
        enabled: root.iconClickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.iconClicked()
      }
      Icon {
        anchors.centerIn: parent
        name: root.icon
        filled: root.checked
        color: root.checked ? Theme.primaryInk : Theme.text
      }
    }
    Column {
      Layout.fillWidth: true
      RowLayout {
        width: parent.width
        spacing: 8
        StyledText { text: root.title; font.bold: true }
        StyledText {
          Layout.fillWidth: true
          visible: text !== ""
          text: root.titleDetail
          color: Theme.subtext
          font.pixelSize: Theme.fontSizeSmall
          elide: Text.ElideRight
        }
      }
      // the subtitle gives way first: the detail (IP) always stays whole
      Row {
        width: parent.width
        visible: root.subtitle !== "" || root.subtitleDetail !== ""
        StyledText {
          width: Math.min(implicitWidth, parent.width - subDetail.implicitWidth)
          text: root.subtitle
          color: Theme.subtext
          font.pixelSize: Theme.fontSizeSmall
          elide: Text.ElideRight
        }
        StyledText {
          id: subDetail
          text: root.subtitle && root.subtitleDetail ? ` · ${root.subtitleDetail}` : root.subtitleDetail
          color: Theme.subtext
          font.pixelSize: Theme.fontSizeSmall
        }
      }
    }
    Switch {
      visible: root.hasSwitch
      Layout.rightMargin: 4
      checked: root.checked
      onToggled: root.toggled()
    }
  }

  Column {
    id: list
    x: 8
    y: header.y + header.height + 8
    width: parent.width - 16
    spacing: 2
    opacity: root.expanded ? 1 : 0
    Behavior on opacity { Anim { duration: Theme.durEffects } }
  }
}
