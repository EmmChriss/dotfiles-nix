import QtQuick
import Quickshell.Hyprland

// Workspaces of this monitor with app icons of their windows and a sliding
// active indicator (DMS-style pill).
Rectangle {
  id: root
  required property var bar
  property Item activeItem: null
  // this bar's monitor has focus: filled indicator; otherwise an outline
  readonly property bool focused: Hyprland.focusedMonitor === bar.monitor

  readonly property var workspaces: Hyprland.workspaces.values
    .filter(w => w.id > 0 && w.monitor === root.bar.monitor)
    .sort((a, b) => a.id - b.id)

  function cycle(step) {
    const ws = workspaces;
    const i = ws.indexOf(bar.monitor?.activeWorkspace);
    const next = ws[(i + step + ws.length) % ws.length];
    if (next) next.activate();
  }

  implicitWidth: row.implicitWidth + 6
  implicitHeight: Theme.pillHeight
  radius: height / 2
  color: Theme.surfaceContainerHigh

  WheelArea { anchors.topMargin: -Theme.edgeReach; onScrolled: s => root.cycle(-s) }

  Rectangle {
    id: indicator
    visible: root.activeItem !== null
    x: row.x + (root.activeItem?.x ?? 0)
    y: 3
    width: root.activeItem?.width ?? 0
    height: parent.height - 6
    radius: height / 2
    color: root.focused ? Theme.primary : "transparent"
    border.width: root.focused ? 0 : 2
    border.color: Theme.primary
    Behavior on color { CAnim {} }
    // both edges use the same curve so it never looks like two workspaces are lit
    Behavior on x { Anim { duration: 220; easing.bezierCurve: Theme.curveDecel } }
    Behavior on width { Anim { duration: 220; easing.bezierCurve: Theme.curveDecel } }
  }

  Row {
    id: row
    x: 3
    anchors.verticalCenter: parent.verticalCenter

    Repeater {
      model: root.workspaces

      Item {
        id: ws
        required property var modelData
        readonly property bool current: root.bar.monitor?.activeWorkspace === modelData
        // one entry per app: { appId, count, active }
        readonly property var apps: {
          const byApp = {};
          for (const t of modelData.toplevels.values) {
            const id = t.wayland?.appId || t.lastIpcObject?.class || "";
            const title = t.title ?? "";
            const rule = Theme.windowRule(title, id);
            const key = rule ? rule.glyph : id;
            if (!byApp[key]) byApp[key] = { appId: id, title: title, count: 0, active: false };
            const entry = byApp[key];
            entry.count++;
            if (t.activated) entry.active = true;
          }
          return Object.values(byApp);
        }

        onCurrentChanged: if (current) root.activeItem = ws
        Component.onCompleted: if (current) root.activeItem = ws

        implicitWidth: content.implicitWidth + 16
        implicitHeight: Theme.pillHeight - 6

        Rectangle {
          anchors.fill: parent
          radius: height / 2
          color: ws.modelData.urgent ? Theme.alpha(Theme.warning, 0.35)
               : mouse.containsMouse && !ws.current ? Theme.alpha(Theme.text, 0.08) : "transparent"
          Behavior on color { CAnim {} }
        }

        // normal colors; under a filled indicator the ink copy below covers it
        WorkspaceContent {
          id: content
          anchors.centerIn: parent
          name: ws.modelData.name
          apps: ws.apps
          current: ws.current
          labelColor: ws.current && !root.focused ? Theme.primary
                    : ws.apps.length > 0 ? Theme.text : Theme.alpha(Theme.subtext, 0.6)
          iconTint: ws.current && !root.focused ? Theme.primary : Theme.text
        }

        // ink copy, clipped to the part of the filled indicator over this workspace
        Item {
          id: inkClip
          x: indicator.x - row.x - ws.x
          width: indicator.width
          height: ws.height
          clip: true
          visible: root.focused && indicator.visible && x < ws.width && x + width > 0
          WorkspaceContent {
            x: content.x - inkClip.x
            y: content.y
            name: ws.modelData.name
            apps: ws.apps
            current: ws.current
            labelColor: Theme.primaryInk
            iconTint: Theme.primaryInk
          }
        }

        MouseArea {
          id: mouse
          anchors.fill: parent
          anchors.topMargin: -(Theme.edgeReach + (Theme.pillHeight - ws.height) / 2)   // up to the screen edge
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: ws.modelData.activate()
        }
      }
    }
  }
}
