import QtQuick
import Quickshell.Io

// Long-running monitor process (nmcli monitor, ip monitor, udevadm monitor, ...)
// that replaces polling: `fired` is emitted once per burst of output lines
// (debounced), optionally only for lines `accept(line)` returns true for.
// Restarted a few seconds after it exits (e.g. the daemon restarted).
Process {
  id: root
  property int debounce: 300
  property var accept: null   // line => bool; null accepts every line
  signal fired()

  running: true
  stdout: SplitParser {
    onRead: data => { if (!root.accept || root.accept(data)) burst.restart(); }
  }
  onExited: restart.start()

  property Timer _burst: Timer { id: burst; interval: root.debounce; onTriggered: root.fired() }
  property Timer _restart: Timer { id: restart; interval: 5000; onTriggered: root.running = true }
}
