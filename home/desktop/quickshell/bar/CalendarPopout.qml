import QtQuick
import QtQuick.Layouts

Popout {
  id: root
  required property date now
  contentWidth: 320
  property int monthOffset: 0
  onOpenChanged: if (open) monthOffset = 0

  readonly property date viewMonth: new Date(now.getFullYear(), now.getMonth() + monthOffset, 1)
  readonly property int lead: (viewMonth.getDay() + 6) % 7   // Monday first

  // strftime %W (weeks start Monday; days before the first Monday are week 0), as waybar
  function weekNumber(d) {
    const yday = Math.round((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) - Date.UTC(d.getFullYear(), 0, 1)) / 864e5);
    return Math.floor((yday + 7 - (d.getDay() + 6) % 7) / 7);
  }

  function sameDay(a, b) {
    return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
  }

  Column {
    width: parent.width
    leftPadding: 8
    topPadding: 4
    StyledText { text: `${Qt.formatDate(root.now, "dddd")} · Week ${root.weekNumber(root.now)}`; color: Theme.primary; font.bold: true }
    StyledText { text: Qt.formatDate(root.now, "MMMM d, yyyy"); font.pixelSize: 22; font.bold: true }
  }

  Rectangle {
    width: parent.width
    implicitHeight: cal.implicitHeight + 20
    radius: Theme.cardRadius
    color: Theme.surfaceContainerHigh

    Column {
      id: cal
      x: 10; y: 10
      width: parent.width - 20
      spacing: 6

      RowLayout {
        width: parent.width
        IconButton { icon: "chevron_left"; size: 32; onClicked: root.monthOffset-- }
        StyledText {
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignHCenter
          font.bold: true
          text: Qt.formatDate(root.viewMonth, "MMMM yyyy")
          MouseArea { anchors.fill: parent; onClicked: root.monthOffset = 0 }
        }
        IconButton { icon: "chevron_right"; size: 32; onClicked: root.monthOffset++ }
      }

      Grid {
        id: grid
        columns: 7
        width: parent.width
        readonly property real cell: width / 7

        Repeater {
          model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
          StyledText {
            required property string modelData
            width: grid.cell; height: 24
            horizontalAlignment: Text.AlignHCenter
            text: modelData
            color: Theme.subtext
            font.pixelSize: Theme.fontSizeSmall - 1
          }
        }
        Repeater {
          model: 42
          Item {
            id: day
            required property int index
            readonly property date date: new Date(root.viewMonth.getFullYear(), root.viewMonth.getMonth(), 1 - root.lead + index)
            readonly property bool today: root.sameDay(date, root.now)
            readonly property bool inMonth: date.getMonth() === root.viewMonth.getMonth()
            width: grid.cell
            height: 36
            Rectangle {
              anchors.centerIn: parent
              width: 34; height: 34; radius: 17
              color: day.today ? Theme.primary : mouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
              Behavior on color { CAnim {} }
            }
            StyledText {
              anchors.centerIn: parent
              text: day.date.getDate()
              font.bold: day.today
              color: day.today ? Theme.primaryInk : Theme.text
              opacity: day.inMonth ? 1 : 0.35
            }
            MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true }
          }
        }
        WheelHandler {
          onWheel: e => root.monthOffset += e.angleDelta.y > 0 ? -1 : 1
        }
      }
    }
  }
}
