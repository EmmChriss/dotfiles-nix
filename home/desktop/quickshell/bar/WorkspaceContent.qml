import QtQuick

// One workspace's label + app icons. Workspaces draws it twice: in normal
// colors, and in ink colors clipped to the active indicator so the inversion
// follows the indicator exactly while it slides.
Row {
  id: root
  required property string name
  // one entry per app: { appId, title, count, active }
  required property var apps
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
    model: root.apps
    Item {
      required property var modelData
      anchors.verticalCenter: parent.verticalCenter
      implicitWidth: 16
      implicitHeight: 16
      AppIcon {
        anchors.fill: parent
        appId: parent.modelData.appId
        title: parent.modelData.title
        tint: root.iconTint
        opacity: parent.modelData.active || root.current ? 1 : 0.65
        Behavior on tint { CAnim {} }
      }
      Rectangle {
        visible: parent.modelData.count > 1
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: -3
        width: 11; height: 11; radius: 5.5
        color: Theme.surfaceContainerHighest
        StyledText {
          anchors.centerIn: parent
          text: parent.parent.modelData.count
          font.pixelSize: 8
          font.bold: true
        }
      }
    }
  }
}
