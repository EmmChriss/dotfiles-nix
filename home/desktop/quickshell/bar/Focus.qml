pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Monitor holding keyboard focus. With follow_mouse = 2, Hyprland's focusedMonitor
// follows the cursor (focusedmon event on hover) while keyboard focus stays put,
// so track it from the events that really move focus: a window getting focus and
// a workspace switch. Hover only emits focusedmon, which is ignored here.
// Until the first such event this follows focusedMonitor.
Singleton {
  id: root
  property var monitor: Hyprland.focusedMonitor

  // run after Quickshell applied the event to its own model (rawEvent fires first)
  function fromToplevel() {
    const m = Hyprland.activeToplevel?.workspace?.monitor;
    if (m) root.monitor = m;
  }
  function fromWorkspace(id: int) {
    const w = Hyprland.workspaces.values.find(w => w.id === id);
    root.monitor = w?.monitor ?? Hyprland.focusedMonitor;
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      switch (event.name) {
      case "activewindowv2":   // data: window address, empty when nothing has focus
        if (event.data) Qt.callLater(root.fromToplevel);
        break;
      case "workspacev2":      // data: "id,name"
        Qt.callLater(root.fromWorkspace, parseInt(event.data));
        break;
      }
    }
  }
}
