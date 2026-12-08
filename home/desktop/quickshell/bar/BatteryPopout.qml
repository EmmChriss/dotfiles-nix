import QtQuick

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

  onOpenChanged: {
    Sys.batteryDetail = open;
    if (open) { Sys.refreshRapidCharge(); Sys.refreshBattery(); }
  }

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

  Section {
    verticalPadding: 12
    InfoRows {
      width: parent.width
      // functions: the list stays constant while the values update
      rows: [
        [() => Sys.batCharging ? "Time to full" : "Time left",
         () => Sys.batTime || (Sys.batPlugged ? "—" : "Calculating…")],
        [() => Sys.batCharging ? "Charging at" : "Power draw",
         () => Sys.batPowerW > 0.05 ? `${Sys.batPowerW.toFixed(1)} W` : "—"],
        ["Energy", () => `${Sys.batEnergyWh.toFixed(1)} / ${Sys.batFullWh.toFixed(1)} Wh`],
        ["Health", () => `${Sys.batHealth}% of ${Sys.batDesignWh.toFixed(1)} Wh design`],
        ["Cycles", () => Sys.batCycles > 0 ? `${Sys.batCycles}` : "—"],
      ]
    }
  }
}
