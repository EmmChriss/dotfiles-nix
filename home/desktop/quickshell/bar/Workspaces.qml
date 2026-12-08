import QtQuick
import Quickshell
import Quickshell.Hyprland

// Workspaces of this monitor with app icons of their windows and a sliding
// active indicator (DMS-style pill). Items span the bar's full height (the
// visuals are pill-sized and centered), so workspaces are clickable with the
// cursor pushed against the screen edge.
Item {
  id: root
  required property var bar
  property Item activeItem: null
  // this bar's monitor has focus: filled indicator; otherwise an outline
  readonly property bool focused: Hyprland.focusedMonitor === bar.monitor
  readonly property int itemHeight: Theme.pillHeight - 6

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
  implicitHeight: Theme.barHeight

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: Theme.pillHeight
    radius: height / 2
    color: Theme.surfaceContainerHigh
  }

  WheelArea { onScrolled: s => root.cycle(-s) }

  Rectangle {
    id: indicator
    visible: root.activeItem !== null
    x: row.x + (root.activeItem?.x ?? 0)
    y: (root.height - root.itemHeight) / 2
    width: root.activeItem?.width ?? 0
    height: root.itemHeight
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

    Repeater {
      // ScriptModel diffs by identity: workspaces coming and going keep the others' delegates
      model: ScriptModel { values: root.workspaces }

      Item {
        id: ws
        required property var modelData
        readonly property bool current: root.bar.monitor?.activeWorkspace === modelData
        // app key (rule glyph or app id) -> { appId, title, count, active }
        readonly property var appInfo: {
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
          return byApp;
        }
        readonly property var appKeys: Object.keys(appInfo)

        onCurrentChanged: if (current) root.activeItem = ws
        Component.onCompleted: if (current) root.activeItem = ws

        implicitWidth: content.implicitWidth + 16
        implicitHeight: root.height

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width
          height: root.itemHeight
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
          keys: ws.appKeys
          info: ws.appInfo
          current: ws.current
          labelColor: ws.current && !root.focused ? Theme.primary
                    : ws.appKeys.length > 0 ? Theme.text : Theme.alpha(Theme.subtext, 0.6)
          iconTint: ws.current && !root.focused ? Theme.primary : Theme.text
        }

        // ink copy, clipped to the part of the filled indicator over this workspace;
        // only loaded while the indicator overlaps it
        Item {
          id: inkClip
          x: indicator.x - row.x - ws.x
          width: indicator.width
          height: ws.height
          clip: true
          visible: root.focused && indicator.visible && x < ws.width && x + width > 0
          Loader {
            active: inkClip.visible
            x: content.x - inkClip.x
            y: content.y
            sourceComponent: WorkspaceContent {
              name: ws.modelData.name
              keys: ws.appKeys
              info: ws.appInfo
              current: ws.current
              labelColor: Theme.primaryInk
              iconTint: Theme.primaryInk
            }
          }
        }

        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: ws.modelData.activate()
        }
      }
    }
  }
}
