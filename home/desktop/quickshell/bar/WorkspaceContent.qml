import QtQuick
import Quickshell

// One workspace's label + app icons. Workspaces draws it twice: in normal
// colors, and in ink colors clipped to the active indicator so the inversion
// follows the indicator exactly while it slides.
Row {
  id: root
  required property string name
  // app keys, and key -> { appId, title, count, active }. Keyed so a title or
  // focus change updates the icons in place instead of recreating them.
  required property var keys
  required property var info
  property bool current: false
  property color labelColor: Theme.text
  property color iconTint: Theme.text

  spacing: 5

  StyledText {
    anchors.verticalCenter: parent.verticalCenter
    text: root.name
    font.pixelSize: Theme.fontSizeSmall
    font.weight: Font.Medium   // constant: a bold active label is wider and shifts the row
    color: root.labelColor
  }

  Repeater {
    model: ScriptModel { values: root.keys }
    Item {
      id: app
      required property string modelData
      readonly property var entry: root.info[modelData] ?? ({ appId: "", title: "", count: 0, active: false })
      anchors.verticalCenter: parent.verticalCenter
      implicitWidth: 16
      implicitHeight: 16
      AppIcon {
        anchors.fill: parent
        appId: app.entry.appId
        title: app.entry.title
        tint: root.iconTint
        opacity: app.entry.active || root.current ? 1 : 0.65
        Behavior on tint { CAnim {} }
      }
      Rectangle {
        visible: app.entry.count > 1
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: -3
        width: 11; height: 11; radius: 5.5
        color: Theme.surfaceContainerHighest
        StyledText {
          anchors.centerIn: parent
          text: app.entry.count
          font.pixelSize: 8
          font.bold: true
        }
      }
    }
  }
}
