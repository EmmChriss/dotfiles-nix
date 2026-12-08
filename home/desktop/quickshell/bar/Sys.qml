pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Polled system state: cpu, memory, battery, backlight, vpn, keyboard layout.
Singleton {
  id: root

  // --- cpu / load ---
  property int cpuUsage: 0
  property string load: "0.00"
  property var _lastCpu: null

  // --- memory ---
  property real memAvailGiB: 0
  property real memTotalGiB: 0
  property int memUsedPct: 0
  property real swapUsedGiB: 0
  property real swapTotalGiB: 0
  readonly property int swapUsedPct: swapTotalGiB > 0 ? Math.round(100 * swapUsedGiB / swapTotalGiB) : 0
  property int cores: 1

  // --- history (0..1 per sample, newest last) ---
  // 15 minutes of history: one point per 5 s, each the mean of that window's
  // 1 s samples (so short spikes still show)
  readonly property int historyInterval: 5
  readonly property int historySize: 180
  property var _acc: [0, 0, 0, 0]
  property int _accN: 0
  property var cpuHistory: []
  property var loadHistory: []     // load / cores
  property var memHistory: []
  property var swapHistory: []
  function _push(list, v) { return list.concat([Math.max(0, Math.min(1, v))]).slice(-historySize); }
  function sample() {
    const v = [cpuUsage / 100, Number(load) / cores, memUsedPct / 100, swapUsedPct / 100];
    _acc = _acc.map((a, i) => a + v[i]);
    if (++_accN < historyInterval) return;
    const m = _acc.map(a => a / _accN);
    _acc = [0, 0, 0, 0];
    _accN = 0;
    cpuHistory = _push(cpuHistory, m[0]);
    loadHistory = _push(loadHistory, m[1]);
    memHistory = _push(memHistory, m[2]);
    swapHistory = _push(swapHistory, m[3]);
  }

  // --- battery (sysfs; UPower is not running on this system) ---
  property bool batPresent: false
  property int batCapacity: 0
  property string batStatus: "Unknown"
  property real batPowerW: 0
  property real batEnergyWh: 0
  property real batFullWh: 0
  property real batDesignWh: 0
  property int batCycles: 0
  readonly property int batHealth: batDesignWh > 0 ? Math.round(100 * batFullWh / batDesignWh) : 0
  // waybar's states: warning <= 30 %, critical <= 15 % (while not on AC)
  readonly property bool batLow: batCapacity <= 30 && batDischarging
  readonly property bool batCritical: batCapacity <= 15 && batDischarging
  readonly property string batStatusText: batStatus === "Not charging" ? "Plugged in, not charging"
    : batStatus === "Charging" ? (batTime ? `Charging · ${batTime} to full` : "Charging")
    : batStatus === "Discharging" ? (batTime ? `${batTime} left` : "Discharging")
    : batStatus
  readonly property bool batPlugged: batStatus === "Charging" || batStatus === "Not charging" || batStatus === "Full"
  // the icon carries the state: bolt = charging, shield = plugged but held
  // (charge limit), alert = nearly empty, bars = discharging level
  readonly property string batIcon: {
    const c = batCapacity;
    if (batStatus === "Full") return "battery_charging_full";
    if (batCharging) {
      const lv = [[95, "full"], [85, "90"], [70, "80"], [55, "60"], [40, "50"], [25, "30"]].find(l => c >= l[0]);
      return `battery_charging_${lv ? lv[1] : "20"}`;
    }
    if (batPlugged) return "battery_android_frame_shield";
    if (batStatus === "Unknown") return "battery_unknown";
    if (batCritical) return "battery_alert";
    if (c >= 95) return "battery_full";
    return `battery_${Math.max(1, Math.round(c / 100 * 6))}_bar`;
  }
  readonly property bool batCharging: batStatus === "Charging"
  readonly property bool batDischarging: batStatus === "Discharging"
  readonly property string batTime: {
    if (batPowerW <= 0.1) return "";
    const hours = batDischarging ? batEnergyWh / batPowerW
                : batCharging ? (batFullWh - batEnergyWh) / batPowerW : 0;
    if (hours <= 0) return "";
    const h = Math.floor(hours), m = Math.round((hours - h) * 60);
    return `${h}h ${String(m).padStart(2, "0")}m`;
  }

  // --- backlight (via the `bl` script and its cache file) ---
  property int backlight: 0
  // each time `bl` writes its cache file, even with the same value (a key press
  // at 0 or 100 %), so the OSD shows then too
  signal backlightWritten()
  readonly property string backlightIcon: backlight < 34 ? "brightness_low" : backlight < 67 ? "brightness_medium" : "brightness_high"

  // --- rapid charge (`ideapad-rc`, sudo + acpi_call; read on demand, not polled) ---
  property bool rapidCharge: false
  property bool rapidChargeAvailable: false

  // --- storage (df, Theme.storageMounts) ---
  // [{ path, size, avail (bytes), low (bytes, 0 = not watched), isLow, isCritical }]
  property var storage: []
  readonly property var storageLow: storage.filter(s => s.isLow)

  // --- vpn ---
  property bool vpnUp: false

  // --- keyboard (hyprctl -j devices, main keyboard) ---
  property var keyboard: null
  readonly property var layouts: keyboard ? keyboard.layout.split(",") : []
  readonly property var variants: keyboard ? keyboard.variant.split(",") : []
  readonly property int layoutIndex: keyboard?.active_layout_index ?? 0
  readonly property string layout: (layouts[layoutIndex] ?? "").toUpperCase()
  readonly property string layoutSample: layouts.reduce((a, b) => b.length > a.length ? b : a, "").toUpperCase().replace(/./g, "W")
  property var layoutNames: ({})   // "hu(qwerty)" -> "Hungarian (QWERTY)", from xkb-layout-names

  function layoutKey(i: int): string {
    const v = variants[i] ?? "";
    return v ? `${layouts[i]}(${v})` : (layouts[i] ?? "");
  }
  function layoutName(i: int): string {
    return layoutNames[layoutKey(i)] || (i === layoutIndex ? keyboard?.active_keymap : "") || layoutKey(i);
  }
  function setLayout(i: int) {
    Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", String(i)]);
  }

  function setBacklight(pct: int) {
    backlight = Math.max(0, Math.min(100, pct));
    blDebounce.restart();
  }
  function refreshRapidCharge() {
    if (!rapidSet.running) rapidStatus.running = true;
  }
  function setRapidCharge(on: bool) {
    rapidCharge = on;   // optimistic; rapidStatus corrects it afterwards
    rapidSet.command = ["ideapad-rc", on ? "enable" : "disable"];
    rapidSet.running = true;
  }
  function refreshStorage() { dfProc.running = true; }
  // bytes -> "512M", "8.2G", "236G", "1.2T"
  function fmtBytes(b: real): string {
    const g = b / 1073741824;
    if (g < 1) return `${Math.round(b / 1048576)}M`;
    if (g < 100) return `${g.toFixed(1)}G`;
    if (g < 1024) return `${Math.round(g)}G`;
    return `${(g / 1024).toFixed(1)}T`;
  }
  function toggleVpn() {
    Quickshell.execDetached(["systemctl", vpnUp ? "stop" : "start", `wg-quick-${Theme.vpnInterface}.service`]);
  }
  function run(cmd) {
    Quickshell.execDetached(cmd);
  }
  function runInTerminal(cmd) {
    Quickshell.execDetached(Theme.terminal.concat(cmd));
  }

  Timer {
    interval: 1000; running: true; repeat: true; triggeredOnStart: true
    onTriggered: { root.sample(); stat.reload(); loadavg.reload(); meminfo.reload(); vpnCheck.running = true; }
  }
  Timer {
    interval: 5000; running: true; repeat: true; triggeredOnStart: true
    onTriggered: bat.reload()
  }
  Timer {
    interval: 30000; running: true; repeat: true; triggeredOnStart: true
    onTriggered: root.refreshStorage()
  }

  FileView {
    id: stat; path: "/proc/stat"
    onLoaded: {
      const lines = text().split("\n");
      root.cores = Math.max(1, lines.filter(l => /^cpu\d/.test(l)).length);
      const f = lines[0].trim().split(/\s+/).slice(1).map(Number);
      const total = f.reduce((a, b) => a + b, 0), idle = f[3] + (f[4] ?? 0);
      if (root._lastCpu) {
        const dt = total - root._lastCpu.total, di = idle - root._lastCpu.idle;
        if (dt > 0) root.cpuUsage = Math.round(100 * (1 - di / dt));
      }
      root._lastCpu = { total, idle };
    }
  }
  FileView {
    id: loadavg; path: "/proc/loadavg"
    onLoaded: root.load = Number(text().split(" ")[0]).toFixed(2)
  }
  FileView {
    id: meminfo; path: "/proc/meminfo"
    onLoaded: {
      const kb = k => Number((text().match(new RegExp(`^${k}:\\s+(\\d+)`, "m")) ?? [0, 0])[1]);
      const total = kb("MemTotal"), avail = kb("MemAvailable");
      root.memAvailGiB = avail / 1048576;
      root.memTotalGiB = total / 1048576;
      root.swapTotalGiB = kb("SwapTotal") / 1048576;
      root.swapUsedGiB = (kb("SwapTotal") - kb("SwapFree")) / 1048576;
      if (total > 0) root.memUsedPct = Math.round(100 * (1 - avail / total));
    }
  }
  FileView {
    id: bat; path: `/sys/class/power_supply/${Theme.battery}/uevent`; printErrors: false
    onLoadFailed: root.batPresent = false
    onLoaded: {
      const v = {};
      for (const line of text().split("\n")) {
        const i = line.indexOf("=");
        if (i > 0) v[line.slice(0, i).replace("POWER_SUPPLY_", "")] = line.slice(i + 1);
      }
      root.batPresent = v.PRESENT === "1";
      root.batCapacity = Number(v.CAPACITY ?? 0);
      root.batStatus = v.STATUS ?? "Unknown";
      root.batPowerW = Number(v.POWER_NOW ?? 0) / 1e6;
      root.batEnergyWh = Number(v.ENERGY_NOW ?? 0) / 1e6;
      root.batFullWh = Number(v.ENERGY_FULL ?? 0) / 1e6;
      root.batDesignWh = Number(v.ENERGY_FULL_DESIGN ?? 0) / 1e6;
      root.batCycles = Number(v.CYCLE_COUNT ?? 0);
    }
  }

  // `bl` keeps the user-facing (linear) level in $XDG_RUNTIME_DIR/bl
  FileView {
    id: blFile
    path: `${Quickshell.env("XDG_RUNTIME_DIR")}/bl`
    watchChanges: true; printErrors: false
    onFileChanged: reload()
    onLoaded: if (!blDebounce.running) {
      root.backlight = parseInt(text()) || 0;
      root.backlightWritten();
    }
  }
  Process {
    // creates the cache file if missing
    running: true; command: ["bl"]
    onExited: blFile.reload()
  }
  Timer {
    id: blDebounce; interval: 40
    onTriggered: Quickshell.execDetached(["bl", String(root.backlight)])
  }

  // df skips paths it can't stat (exit code != 0, other lines still printed); a path
  // that isn't mounted reports its parent mount, so it's matched by target
  Process {
    id: dfProc
    command: ["df", "-B1", "--output=size,avail,target"].concat(Theme.storageMounts.map(m => m.path))
    stdout: StdioCollector {
      onStreamFinished: {
        const byTarget = {};
        for (const line of text.trim().split("\n").slice(1)) {
          const m = line.trim().match(/^(\d+)\s+(\d+)\s+(.+)$/);
          if (m) byTarget[m[3]] = { size: Number(m[1]), avail: Number(m[2]) };
        }
        root.storage = Theme.storageMounts.filter(c => byTarget[c.path]).map(c => {
          const d = byTarget[c.path];
          const low = (c.low ?? 0) * 1073741824;
          return { path: c.path, size: d.size, avail: d.avail, low: low,
                   isLow: low > 0 && d.avail < low, isCritical: low > 0 && d.avail < low / 2 };
        });
      }
    }
  }

  Process {
    id: rapidStatus
    running: true
    command: ["ideapad-rc", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        const s = text.trim();
        root.rapidChargeAvailable = s === "on" || s === "off";
        if (root.rapidChargeAvailable) root.rapidCharge = s === "on";
      }
    }
  }
  Process {
    id: rapidSet
    onExited: rapidStatus.running = true
  }

  Process {
    id: vpnCheck
    command: ["test", "-e", `/sys/class/net/${Theme.vpnInterface}`]
    onExited: code => root.vpnUp = code === 0
  }

  Process {
    id: kbProc
    running: true
    command: ["hyprctl", "-j", "devices"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const kbs = JSON.parse(text).keyboards;
          const kb = kbs.find(k => k.main) ?? kbs[0] ?? null;
          const changed = !root.keyboard || kb?.layout !== root.keyboard.layout || kb?.variant !== root.keyboard.variant;
          root.keyboard = kb;
          if (kb && changed) {
            namesProc.command = ["xkb-layout-names", kb.layout, kb.variant];
            namesProc.running = true;
          }
        } catch (e) {}
      }
    }
  }
  Process {
    id: namesProc
    stdout: StdioCollector {
      onStreamFinished: {
        const names = {};
        for (const line of text.split("\n")) {
          const [l, v, d] = line.split("\t");
          if (l && d) names[v ? `${l}(${v})` : l] = d;
        }
        root.layoutNames = names;
      }
    }
  }
  Connections {
    target: Hyprland
    function onRawEvent(ev) {
      if (ev.name === "activelayout") kbProc.running = true;
    }
  }
}
