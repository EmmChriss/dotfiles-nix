//@ pragma UseQApplication
// no extra render threads
//@ pragma Env QSG_RENDER_LOOP=basic
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
  Variants {
    id: bars
    model: Quickshell.screens
    Bar {}
  }

  Osd { bars: bars.instances }

  // Quickshell fills Hyprland's monitor list (and focusedMonitor) lazily, a second
  // or two after start; ask right away so IPC toggles and the OSD work immediately
  Component.onCompleted: Hyprland.refreshMonitors()

  // e.g. `qs -c bar ipc call bar toggle network` (network | audio | system | battery | keyboard | calendar | power)
  IpcHandler {
    target: "bar"
    function toggle(name: string): void {
      for (const b of bars.instances)
        if (b.monitor === Hyprland.focusedMonitor) b.toggle(name);
    }
  }
}
