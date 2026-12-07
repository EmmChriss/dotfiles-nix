import QtQuick
import Quickshell

Popout {
  id: root
  contentWidth: 380
  property bool showNetworks: false
  property bool showDevices: false
  property string pskTarget: ""      // ssid whose password field is open
  onOpenChanged: if (!open) { showNetworks = false; showDevices = false; pskTarget = ""; }
  onPskTargetChanged: if (pskTarget !== "") Qt.callLater(() => psk.focusInput())

  // scan / discover only while the lists are visible
  Binding {
    when: Net.wifi !== null
    target: Net.wifi
    property: "scannerEnabled"
    value: root.open && root.showNetworks && Net.wifiEnabled
  }
  Binding {
    when: Net.adapter !== null
    target: Net.adapter
    property: "discovering"
    value: root.open && root.showDevices && Net.btEnabled
  }

  // ---------------- Wi-Fi ----------------
  Card {
    icon: Net.wifiIcon
    title: "Wi-Fi"
    titleDetail: Net.wifi?.name ?? ""
    subtitle: !Net.wifiEnabled ? "Off" : Net.wifiNetwork?.name ?? "Not connected"
    subtitleDetail: Net.wifiNetwork ? Net.ipOf(Net.wifi) : ""
    hasSwitch: true
    checked: Net.wifiEnabled
    expanded: Net.wifiEnabled
    onToggled: Net.setWifi(!Net.wifiEnabled)

    Repeater {
      model: Net.wifiNetwork ? [Net.wifiNetwork] : []
      NetworkRow {}
    }
    ListRow {
      icon: "wifi_find"
      text: "Other Networks"
      trailingIcon: root.showNetworks ? "expand_less" : "expand_more"
      onClicked: { root.showNetworks = !root.showNetworks; root.pskTarget = ""; }
    }
    Loader {
      width: parent.width
      active: root.showNetworks
      visible: active
      sourceComponent: ScrollList {
        items: Net.networks.filter(n => !n.connected)
        keyOf: n => n.name
        delegate: NetworkRow {
          pending: root.pskTarget === modelData.name
          onRequestPassword: net => root.pskTarget = root.pskTarget === net.name ? "" : net.name
        }
      }
    }
    PasswordField {
      id: psk
      visible: root.pskTarget !== ""
      ssid: root.pskTarget
      onSubmitted: password => {
        const net = Net.networks.find(n => n.name === root.pskTarget);
        if (net) net.connectWithPsk(password);
        root.pskTarget = "";
      }
      onCancelled: root.pskTarget = ""
    }
  }

  // ---------------- Ethernet ----------------
  Card {
    visible: Net.wiredDevice !== null
    icon: "lan"
    title: "Ethernet"
    titleDetail: Net.wiredDevice?.name ?? ""
    subtitle: Net.wired ? Net.connectionOf(Net.wired) || "Connected"
      : Net.wiredLink ? "Disconnected" : "Cable unplugged"
    subtitleDetail: Net.wired ? Net.ipOf(Net.wired) : ""
    hasSwitch: true
    checked: Net.wired !== null
    onToggled: Net.setWired(Net.wired === null)
  }

  // ---------------- VPN ----------------
  Card {
    icon: "vpn_lock"
    title: "VPN"
    titleDetail: Theme.vpnInterface
    subtitle: Sys.vpnUp ? "Connected" : "Off"
    subtitleDetail: Sys.vpnUp ? (Net.addresses[Theme.vpnInterface] ?? [])[0] ?? "" : ""
    hasSwitch: true
    checked: Sys.vpnUp
    onToggled: Sys.toggleVpn()
  }

  // ---------------- Bluetooth (same layout as Wi-Fi) ----------------
  Card {
    icon: Net.btIcon
    title: "Bluetooth"
    titleDetail: Net.adapter?.adapterId ?? ""
    subtitle: !Net.btEnabled ? (Net.btBlocked ? "Off (blocked)" : "Off")
      : Net.btConnected.length > 0 ? Net.btConnected.map(d => d.name || d.address).join(", ")
      : "No device connected"
    hasSwitch: Net.adapter !== null
    checked: Net.btEnabled
    expanded: Net.btEnabled
    onToggled: Net.setBluetooth(!Net.btEnabled)

    Repeater {
      model: Net.btConnected
      BluetoothRow {}
    }
    ListRow {
      icon: "bluetooth_searching"
      text: "Other Devices"
      detail: root.showDevices && Net.adapter?.discovering ? "Searching…" : ""
      trailingIcon: root.showDevices ? "expand_less" : "expand_more"
      onClicked: root.showDevices = !root.showDevices
    }
    Loader {
      width: parent.width
      active: root.showDevices
      visible: active
      sourceComponent: ScrollList {
        items: Net.btOthers
        keyOf: d => d.address
        delegate: BluetoothRow {}
      }
    }
  }
}
