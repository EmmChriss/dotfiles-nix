import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

Pill {
  id: root
  required property var bar
  visible: SystemTray.items.values.length > 0
  padding: 9
  spacing: 8

  Repeater {
    model: SystemTray.items
    Item {
      id: item
      required property SystemTrayItem modelData
      implicitWidth: 16
      implicitHeight: Theme.barHeight   // full height: clickable at the screen edge
      IconImage {
        anchors.centerIn: parent
        width: 16; height: 16
        source: item.modelData.icon
        asynchronous: true
      }
      MouseArea {
        anchors.fill: parent
        anchors.leftMargin: -4
        anchors.rightMargin: -4
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
          const it = item.modelData;
          if (m.button === Qt.MiddleButton) it.secondaryActivate();
          else if (m.button === Qt.RightButton || it.onlyMenu) {
            if (it.hasMenu) {
              const p = item.mapToItem(null, 0, root.height);
              it.display(root.bar, p.x, p.y + 4);
            }
          } else it.activate();
        }
        onWheel: w => item.modelData.scroll(w.angleDelta.y, false)
      }
    }
  }
}
