import QtQuick

// Label / value rows (small text, value right-aligned). `rows` is a list of
// [label, value] pairs; either may be a function, evaluated in the delegate's
// binding, so a constant list stays put while the values update.
Column {
  id: root
  property var rows: []
  function val(x) { return typeof x === "function" ? x() : x; }

  spacing: 6

  Repeater {
    model: root.rows
    Item {
      required property var modelData
      width: root.width
      implicitHeight: Math.max(k.implicitHeight, v.implicitHeight)
      StyledText { id: k; text: root.val(parent.modelData[0]); color: Theme.subtext; font.pixelSize: Theme.fontSizeSmall }
      StyledText {
        id: v
        anchors.right: parent.right
        horizontalAlignment: Text.AlignRight
        text: root.val(parent.modelData[1])
        font.pixelSize: Theme.fontSizeSmall
      }
    }
  }
}
