import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io

// Workspaces left, window title centered, grouped status pills right.
// Each group opens its own popout.
PanelWindow {
  id: bar
  required property var modelData
  screen: modelData
  readonly property var monitor: Hyprland.monitorFor(screen)

  property string openPopup: ""
  function toggle(name) { openPopup = openPopup === name ? "" : name; }

  anchors { top: true; left: true; right: true }
  implicitHeight: Theme.barHeight
  color: "transparent"
  WlrLayershell.namespace: "quickshell-bar"
  // popups of a layer surface only get keyboard input if the layer allows it
  WlrLayershell.keyboardFocus: openPopup !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  SystemClock { id: clock; precision: SystemClock.Minutes }

  function clockText(d) { return Qt.formatDateTime(d, "MMM d ddd HH:mm"); }   // week number is in the calendar popup

  // window title of this output (waybar separate-outputs)
  property var titleToplevel: null
  // Hyprland keeps activeToplevel on the last window when switching to an empty
  // workspace, so the focused window only counts while it's on this monitor's
  // visible workspace (or a special workspace shown on it)
  function visibleHere(t): bool {
    const w = t?.workspace;
    return !!w && (w === bar.monitor?.activeWorkspace || (w.name.startsWith("special:") && w.monitor === bar.monitor));
  }
  function updateTitle() {
    const t = bar.focusedToplevel;
    const ws = bar.monitor?.activeWorkspace;
    if (visibleHere(t)) titleToplevel = t;
    // focused window is elsewhere (unfocused output, cursor-only monitor focus with
    // follow_mouse = 2, or a popout blanking activeToplevel): keep the last title
    // while it's still on the visible workspace, else show one of its windows
    // (none on an empty workspace)
    else if (!titleToplevel || titleToplevel.workspace !== ws) titleToplevel = ws?.toplevels.values[0] ?? null;
  }
  Connections {
    target: Hyprland
    function onActiveToplevelChanged() {
      if (Hyprland.activeToplevel) bar.startupActive = "";
      bar.updateTitle();
    }
    function onFocusedMonitorChanged() { bar.updateTitle(); }
  }
  Connections {
    target: bar.monitor
    function onActiveWorkspaceChanged() { bar.updateTitle(); }
  }
  onMonitorChanged: updateTitle()
  // Hyprland.activeToplevel stays null until the first focus change after startup,
  // so seed the focused window once from hyprctl (matched by address).
  // Its monitor may resolve later than the toplevel itself.
  property string startupActive: ""
  Process {
    running: true
    command: ["hyprctl", "-j", "activewindow"]
    stdout: StdioCollector {
      onStreamFinished: { try { bar.startupActive = (JSON.parse(text).address ?? "").replace(/^0x/, ""); } catch (e) {} }
    }
  }
  readonly property var focusedToplevel: Hyprland.activeToplevel
    ?? (startupActive ? Hyprland.toplevels.values.find(t => String(t.address).replace(/^0x/, "") === startupActive) : null)
    ?? null
  // moving the focused window to another workspace / monitor
  readonly property var focusedToplevelWorkspace: focusedToplevel?.workspace ?? null
  onFocusedToplevelChanged: updateTitle()
  onFocusedToplevelWorkspaceChanged: updateTitle()
  Component.onCompleted: updateTitle()

  Rectangle {
    anchors.fill: parent
    color: Theme.alpha(Theme.surface, 0.92)
  }

  // --- left ---
  Row {
    id: left
    anchors.left: parent.left
    anchors.leftMargin: Theme.barPadding
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.spacing
    Workspaces { bar: bar }
  }

  // --- center ---
  // --- middle: title, left-justified in the gap after the workspaces ---
  RowLayout {
    id: title
    x: Math.round(left.x + left.width + 2 * Theme.barPadding)   // whole pixels: crisp text
    anchors.verticalCenter: parent.verticalCenter
    width: Math.max(0, right.x - x - 2 * Theme.barPadding)
    spacing: 8
    visible: bar.titleToplevel !== null
    AppIcon {
      size: 18
      appId: bar.titleToplevel?.wayland?.appId ?? ""
      title: bar.titleToplevel?.title ?? ""
    }
    StyledText {
      Layout.fillWidth: true
      text: bar.titleToplevel?.title ?? ""
      font.bold: true
      elide: Text.ElideRight
    }
  }

  // --- right ---
  Row {
    id: right
    anchors.right: parent.right
    anchors.rightMargin: Theme.barPadding
    anchors.verticalCenter: parent.verticalCenter
    spacing: Theme.spacing

    Tray { bar: bar }

    // every interface's state (color = its internet access): ethernet, wifi, vpn, bluetooth
    Pill {
      id: networkPill
      bar: bar; popup: "network"
      readonly property color dim: active ? Theme.alpha(Theme.primaryInk, 0.5) : Theme.alpha(Theme.subtext, 0.5)
      // connected interface: warning = captive portal / limited, error = no internet
      function netInk(dev) {
        const c = Net.connectivityOf(dev);
        return tone(c === 1 ? Theme.error : c === 2 || c === 3 ? Theme.warning : Theme.text);
      }
      Icon {
        visible: Net.wiredDevice !== null
        name: "lan"
        filled: Net.wired !== null
        color: Net.wired ? networkPill.netInk(Net.wired) : networkPill.dim
        opacity: Net.wiredLink ? 1 : 0.5
      }
      RowLayout {
        visible: Net.wifi !== null
        spacing: 3
        Icon {
          name: Net.wifiIcon
          filled: Net.wifiNetwork !== null
          color: Net.wifiNetwork ? networkPill.netInk(Net.wifi) : networkPill.dim
        }
        StyledText {
          visible: Net.wifiNetwork !== null
          Layout.maximumWidth: 140
          text: Net.wifiNetwork?.name ?? ""
          color: networkPill.ink
          elide: Text.ElideRight
        }
      }
      Icon { visible: Net.vpnUp; name: "vpn_lock"; filled: true; color: networkPill.tone(Theme.primary) }
      Icon { visible: Net.btEnabled; name: Net.btIcon; color: networkPill.ink }
    }

    Pill {
      id: audioPill
      bar: bar; popup: "audio"
      onScrolled: s => Audio.setVolume(Audio.volume + s * 0.05)
      RowLayout {
        spacing: 3
        Icon { name: Audio.icon; filled: !Audio.muted; color: audioPill.ink }
        FixedText { text: `${Audio.percent}%`; color: audioPill.ink }
      }
      Icon { visible: Audio.micMuted; name: "mic_off"; color: audioPill.tone(Theme.error) }
      // full bar height, so brightness scrolling works at the screen edge too
      Item {
        implicitWidth: blRow.implicitWidth
        implicitHeight: Theme.barHeight
        RowLayout {
          id: blRow
          anchors.verticalCenter: parent.verticalCenter
          spacing: 3
          Icon { name: Sys.backlightIcon; filled: true; color: audioPill.ink }
          FixedText { text: `${Sys.backlight}%`; color: audioPill.ink }
        }
        // scrolling over brightness changes brightness, elsewhere volume
        WheelArea { onScrolled: s => Sys.setBacklight(Sys.backlight + s * 5) }
      }
    }

    // system module: load, free memory, and low watched mounts; cpu, swap, the
    // graph and all storage are in the popup
    Pill {
      id: systemPill
      bar: bar; popup: "system"
      spacing: 8
      RowLayout {
        spacing: 2
        Icon { name: "speed"; size: 16; color: systemPill.ink }
        FixedText { sample: "00.00"; text: Sys.load; color: systemPill.ink }
      }
      RowLayout {
        spacing: 2
        Icon {
          name: "memory_alt"; size: 16
          color: systemPill.tone(Theme.severity(Sys.memUsedPct >= 90, Sys.memUsedPct >= 85, Theme.text))
        }
        FixedText { sample: "00.0G"; text: `${Sys.memAvailGiB.toFixed(1)}G`; color: systemPill.ink }
      }
      // watched mounts at or above their Theme.storageMounts warning / critical % used
      Repeater {
        model: Sys.storageLow
        RowLayout {
          required property var modelData
          spacing: 2
          Icon {
            name: "hard_drive"; size: 16; filled: true
            color: systemPill.tone(Theme.severity(parent.modelData.isCritical, true, Theme.text))
          }
          StyledText { text: `${parent.modelData.path} ${Sys.fmtBytes(parent.modelData.avail)}`; color: systemPill.ink }
        }
      }
    }

    // battery module: icon carries the state (charging / plugged / low), then %
    Pill {
      id: batteryPill
      bar: bar; popup: "battery"
      visible: Sys.batPresent
      spacing: 3
      Icon {
        id: batIcon
        name: Sys.batIcon
        filled: true
        color: batteryPill.tone(Theme.severity(Sys.batCritical, Sys.batLow, Sys.batCharging ? Theme.success : Theme.text))
        SequentialAnimation on opacity {
          running: Sys.batCritical
          loops: Animation.Infinite
          onRunningChanged: if (!running) batIcon.opacity = 1
          NumberAnimation { to: 0.3; duration: 600 }
          NumberAnimation { to: 1; duration: 600 }
        }
      }
      FixedText { text: `${Sys.batCapacity}%`; color: batteryPill.ink }
    }

    // middle click / scroll cycles the layout
    Pill {
      id: keyboardPill
      bar: bar; popup: "keyboard"
      onClicked: m => { if (m.button === Qt.MiddleButton) Sys.setLayout((Sys.layoutIndex + 1) % Sys.layouts.length); }
      onScrolled: s => Sys.setLayout((Sys.layoutIndex - s + Sys.layouts.length) % Sys.layouts.length)
      FixedText {
        sample: Sys.layoutSample || "WW"
        horizontalAlignment: Text.AlignHCenter
        text: Sys.layout
        font.bold: true
        color: keyboardPill.ink
      }
    }

    Pill {
      id: clockPill
      bar: bar; popup: "calendar"
      StyledText { text: bar.clockText(clock.date); font.bold: true; color: clockPill.ink }
    }

    Pill {
      id: powerPill
      bar: bar; popup: "power"
      padding: 5
      Icon { name: "power_settings_new"; color: powerPill.ink }
    }
  }

  NetworkPopout { pill: networkPill }
  AudioPopout { pill: audioPill }
  SystemPopout { pill: systemPill }
  BatteryPopout { pill: batteryPill }
  KeyboardPopout { pill: keyboardPill }
  CalendarPopout { pill: clockPill; now: clock.date }
  PowerPopout { pill: powerPill }
}
