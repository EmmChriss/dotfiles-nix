pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth

Singleton {
  id: root
  // --- network ---
  readonly property var devices: Networking.devices.values
  readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
  readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired) ?? null
  readonly property var wired: wiredDevice?.connected ? wiredDevice : null
  readonly property bool wiredLink: wiredDevice?.hasLink ?? false
  readonly property var wifiNetwork: wifi?.networks.values.find(n => n.connected) ?? null
  readonly property bool wifiEnabled: Networking.wifiEnabled
  readonly property var networks: (wifi?.networks.values ?? []).slice()
    .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
  readonly property bool connected: wired !== null || wifiNetwork !== null
  readonly property int connectivity: Networking.connectivity

  // ifname -> ["192.168.0.10/24", ...] (IPv4 first)
  property var addresses: ({})
  function ipOf(dev): string { return (addresses[dev?.name] ?? [])[0] ?? ""; }
  // wg-quick isn't NM-managed: up when its interface exists (ip monitor sees it)
  readonly property bool vpnUp: addresses[Theme.vpnInterface] !== undefined
  function toggleVpn() {
    Quickshell.execDetached(["systemctl", vpnUp ? "stop" : "start", `wg-quick-${Theme.vpnInterface}.service`]);
  }

  function signalIcon(strength: real): string {
    return strength >= 0.66 ? "wifi" : strength >= 0.33 ? "wifi_2_bar" : "wifi_1_bar";
  }
  function secured(net): bool {
    return net.security !== WifiSecurityType.Open && net.security !== WifiSecurityType.Owe;
  }
  readonly property string wifiIcon: !wifiEnabled ? "wifi_off"
    : wifiNetwork ? signalIcon(wifiNetwork.signalStrength) : "signal_wifi_statusbar_not_connected"

  function setWifi(on: bool) { Networking.wifiEnabled = on; }
  // NetworkManager allows this for the active session via polkit; no root needed
  function setWired(on: bool) {
    if (wiredDevice) Quickshell.execDetached(["nmcli", "device", on ? "connect" : "disconnect", wiredDevice.name]);
  }

  Process {
    id: ipProc
    command: ["ip", "-j", "addr", "show"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const out = {};
          for (const i of JSON.parse(text)) {
            const a = (i.addr_info ?? []).filter(x => x.family === "inet" || (x.family === "inet6" && x.scope === "global"));
            a.sort((x, y) => (x.family === "inet" ? 0 : 1) - (y.family === "inet" ? 0 : 1));
            out[i.ifname] = a.map(x => `${x.local}/${x.prefixlen}`);
          }
          root.addresses = out;
        } catch (e) {}
      }
    }
  }
  // NM connection (profile) name per device, e.g. eno1 -> "Wired connection 1";
  // Quickshell's wired network name is just the device name
  property var connections: ({})
  function connectionOf(dev): string { return connections[dev?.name] ?? ""; }
  Process {
    id: connProc
    command: ["nmcli", "-t", "-f", "DEVICE,NAME", "connection", "show", "--active"]
    stdout: StdioCollector {
      onStreamFinished: {
        const out = {};
        for (const line of text.split("\n")) {
          const i = line.indexOf(":");
          if (i > 0) out[line.slice(0, i)] = line.slice(i + 1).replace(/\\:/g, ":");
        }
        root.connections = out;
      }
    }
  }
  function refresh() { ipProc.running = true; connProc.running = true; connectivityProc.running = true; }
  // event-driven: NM state changes (devices, connections, connectivity) and
  // kernel address/link changes (also covers wg-quick, which NM doesn't manage);
  // a slow poll as a safety net
  EventStream { command: ["nmcli", "monitor"]; onFired: root.refresh() }
  EventStream { command: ["ip", "monitor", "address", "link"]; onFired: ipProc.running = true }
  Timer {
    interval: 60000; running: true; repeat: true; triggeredOnStart: true
    onTriggered: root.refresh()
  }

  // NM's connectivity per device (best of IPv4/IPv6): 0 unknown, 1 none, 2 portal,
  // 3 limited, 4 full. Quickshell only exposes the global state.
  property var deviceConnectivity: ({})
  function connectivityOf(dev): int { return deviceConnectivity[dev?.name] ?? 0; }
  Process {
    id: connectivityProc
    command: ["nmcli", "-t", "-f", "GENERAL.DEVICE,GENERAL.IP4-CONNECTIVITY,GENERAL.IP6-CONNECTIVITY", "device", "show"]
    stdout: StdioCollector {
      onStreamFinished: {
        const out = {};
        let dev = "";
        for (const line of text.split("\n")) {
          if (line.startsWith("GENERAL.DEVICE:")) dev = line.slice(15);
          else if (dev && line.includes("-CONNECTIVITY:")) {
            const c = parseInt(line.slice(line.indexOf(":") + 1));
            if (!isNaN(c)) out[dev] = Math.max(out[dev] ?? 0, c);
          }
        }
        root.deviceConnectivity = out;
      }
    }
  }

  // --- bluetooth ---
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool btEnabled: adapter?.enabled ?? false
  readonly property bool btBlocked: adapter?.state === BluetoothAdapterState.Blocked
  readonly property var btConnected: Bluetooth.devices.values.filter(d => d.connected)
  // paired-but-disconnected first, then discovered ones that have a name
  readonly property var btOthers: Bluetooth.devices.values
    .filter(d => !d.connected && (d.paired || d.name))
    .sort((a, b) => (b.paired - a.paired) || (a.name ?? "").localeCompare(b.name ?? ""))
  readonly property string btIcon: !btEnabled ? "bluetooth_disabled"
    : btConnected.length > 0 ? "bluetooth_connected" : "bluetooth"

  // The adapter is rfkill soft-blocked when off; BlueZ won't power it on until
  // it's unblocked (the user has an ACL on /dev/rfkill, so no root needed).
  function setBluetooth(on: bool) {
    if (!adapter) return;
    if (on) {
      Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
      btPowerOn.restart();
    } else {
      adapter.enabled = false;
    }
  }
  Timer {
    id: btPowerOn
    interval: 700
    onTriggered: if (root.adapter) root.adapter.enabled = true
  }
  function deviceIcon(dev): string {
    const i = dev?.icon ?? "";
    if (i.includes("headset") || i.includes("headphone")) return "headphones";
    if (i.includes("audio")) return "speaker";
    if (i.includes("mouse")) return "mouse";
    if (i.includes("keyboard")) return "keyboard";
    if (i.includes("phone")) return "smartphone";
    if (i.includes("gaming") || i.includes("joystick")) return "sports_esports";
    return "bluetooth";
  }
}
