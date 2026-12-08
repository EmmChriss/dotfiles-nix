import QtQuick
import QtQuick.Layouts

// Battery details: state, time left / to full, power draw, energy, wear.
Popout {
  id: root
  contentWidth: 320

  Card {
    icon: Sys.batIcon
    title: "Battery"
    titleDetail: Theme.battery
    subtitle: `${Sys.batCapacity}% · ${Sys.batStatusText}`
    checked: true
  }

  onOpenChanged: if (open) Sys.refreshRapidCharge()

  // hidden when `ideapad-rc status` fails (no acpi_call, unknown firmware)
  Card {
    visible: Sys.rapidChargeAvailable
    icon: "bolt"
    title: "Rapid charge"
    subtitle: Sys.rapidCharge ? "On · conservation mode off" : "Off"
    hasSwitch: true
    checked: Sys.rapidCharge
    onToggled: Sys.setRapidCharge(!Sys.rapidCharge)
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
      rowSpacing: 6

      Repeater {
        model: [
          [Sys.batCharging ? "Time to full" : "Time left",
           Sys.batTime || (Sys.batPlugged ? "—" : "Calculating…")],
          [Sys.batCharging ? "Charging at" : "Power draw",
           Sys.batPowerW > 0.05 ? `${Sys.batPowerW.toFixed(1)} W` : "—"],
          ["Energy", `${Sys.batEnergyWh.toFixed(1)} / ${Sys.batFullWh.toFixed(1)} Wh`],
          ["Health", `${Sys.batHealth}% of ${Sys.batDesignWh.toFixed(1)} Wh design`],
          ["Cycles", Sys.batCycles > 0 ? `${Sys.batCycles}` : "—"],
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
