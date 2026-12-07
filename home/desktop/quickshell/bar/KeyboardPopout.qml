import QtQuick
import QtQuick.Layouts

// Layouts and details of the main keyboard, as Hyprland reports them.
Popout {
  id: root
  contentWidth: 320

  Card {
    icon: "keyboard"
    title: Sys.layoutName(Sys.layoutIndex)
    subtitle: Sys.keyboard?.name ?? ""
    checked: true
    Repeater {
      model: Sys.layouts.length
      ListRow {
        required property int index
        icon: "language"
        text: Sys.layoutName(index)
        detail: Sys.layoutKey(index)
        selected: index === Sys.layoutIndex
        onClicked: Sys.setLayout(index)
      }
    }
  }

  Rectangle {
    width: parent.width
    implicitHeight: info.implicitHeight + 24
    radius: Theme.cardRadius
    color: Theme.surfaceContainerHigh

    GridLayout {
      id: info
      x: 14; y: 12
      width: parent.width - 28
      columns: 2
      columnSpacing: 12
      rowSpacing: 6

      Repeater {
        model: [
          ["Model", Sys.keyboard?.model || "—"],
          ["Rules", Sys.keyboard?.rules || "—"],
          ["Options", (Sys.keyboard?.options || "—").split(",").join("\n")],
          ["Caps Lock", Sys.keyboard?.capsLock ? "On" : "Off"],
          ["Num Lock", Sys.keyboard?.numLock ? "On" : "Off"],
        ]
        delegate: Item {
          required property var modelData
          Layout.columnSpan: 2
          Layout.fillWidth: true
          implicitHeight: Math.max(k.implicitHeight, v.implicitHeight)
          StyledText { id: k; text: parent.modelData[0]; color: Theme.subtext; font.pixelSize: Theme.fontSizeSmall }
          StyledText {
            id: v
            anchors.right: parent.right
            horizontalAlignment: Text.AlignRight
            text: parent.modelData[1]
            font.pixelSize: Theme.fontSizeSmall
          }
        }
      }
    }
  }
}
