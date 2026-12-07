import QtQuick
import QtQuick.Layouts

// Password entry for one Wi-Fi network (by name; the network object may be
// replaced by a rescan).
Rectangle {
  id: root
  property string ssid
  signal submitted(string password)
  signal cancelled()

  function focusInput() { input.forceActiveFocus(); }

  width: parent ? parent.width : 0
  implicitHeight: col.implicitHeight + 16
  radius: 12
  color: Theme.surfaceContainerHighest

  Column {
    id: col
    x: 12; y: 8
    width: parent.width - 16
    spacing: 6
    StyledText { text: `Password for ${root.ssid}`; color: Theme.subtext; font.pixelSize: Theme.fontSizeSmall }
    RowLayout {
      width: parent.width
      spacing: 8
      Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: 10
        color: Theme.surfaceContainer
        border.width: input.activeFocus ? 2 : 1
        border.color: input.activeFocus ? Theme.primary : Theme.alpha(Theme.outline, 0.4)
        TextInput {
          id: input
          anchors.fill: parent
          anchors.leftMargin: 10
          anchors.rightMargin: 10
          verticalAlignment: TextInput.AlignVCenter
          echoMode: TextInput.Password
          passwordCharacter: "•"
          color: Theme.text
          selectionColor: Theme.primary
          selectByMouse: true
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
          clip: true
          onAccepted: if (text !== "") { root.submitted(text); text = ""; }
          Keys.onEscapePressed: { text = ""; root.cancelled(); }
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.IBeamCursor
          acceptedButtons: Qt.NoButton
        }
      }
      IconButton {
        icon: "arrow_forward"
        size: 34
        checked: input.text !== ""
        onClicked: if (input.text !== "") { root.submitted(input.text); input.text = ""; }
      }
    }
  }
}
