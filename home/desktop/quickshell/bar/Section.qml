import QtQuick

// Plain popup card: rounded surface with padded content in a Column
// (Card is the one with an icon/title header).
Rectangle {
  id: root
  property int padding: 14
  property int verticalPadding: padding
  property alias spacing: col.spacing
  default property alias content: col.data

  width: parent ? parent.width : 0
  implicitHeight: col.implicitHeight + verticalPadding * 2
  radius: Theme.cardRadius
  color: Theme.surfaceContainerHigh

  Column {
    id: col
    x: root.padding
    y: root.verticalPadding
    width: root.width - root.padding * 2
  }
}
