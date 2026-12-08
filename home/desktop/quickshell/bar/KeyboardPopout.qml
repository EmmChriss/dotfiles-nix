import QtQuick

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

  Section {
    verticalPadding: 12
    InfoRows {
      width: parent.width
      rows: [
        ["Model", () => Sys.keyboard?.model || "—"],
        ["Rules", () => Sys.keyboard?.rules || "—"],
        ["Options", () => (Sys.keyboard?.options || "—").split(",").join("\n")],
        ["Caps Lock", () => Sys.keyboard?.capsLock ? "On" : "Off"],
        ["Num Lock", () => Sys.keyboard?.numLock ? "On" : "Off"],
      ]
    }
  }
}
