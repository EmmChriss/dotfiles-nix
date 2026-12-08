import QtQuick
import Quickshell

// Destructive actions need a second click within 4s.
Popout {
  id: root
  contentWidth: 250
  property string armed: ""
  onOpenChanged: if (!open) armed = ""

  function act(name, cmd, confirm) {
    if (confirm && armed !== name) { armed = name; disarm.restart(); return; }
    armed = "";
    root.dismissed();
    Quickshell.execDetached(cmd);
  }
  Timer { id: disarm; interval: 4000; onTriggered: root.armed = "" }

  Column {
    width: parent.width
    spacing: 2
    ListRow { icon: "bedtime"; text: "Suspend"; onClicked: root.act("suspend", ["systemctl", "suspend"], false) }
    ListRow {
      icon: "restart_alt"
      text: root.armed === "reboot" ? "Click again to restart" : "Restart"
      danger: root.armed === "reboot"
      onClicked: root.act("reboot", ["systemctl", "reboot"], true)
    }
    ListRow {
      icon: "power_settings_new"
      text: root.armed === "poweroff" ? "Click again to power off" : "Power Off"
      danger: root.armed === "poweroff"
      onClicked: root.act("poweroff", ["systemctl", "poweroff"], true)
    }
    ListRow {
      icon: "logout"
      text: root.armed === "logout" ? "Click again to log out" : "Log Out"
      danger: root.armed === "logout"
      onClicked: root.act("logout", ["uwsm", "stop"], true)
    }
  }
}
