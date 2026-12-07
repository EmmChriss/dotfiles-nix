import QtQuick
import QtQuick.Layouts

// Bigger version of the system pill's graph, with current values.
Popout {
  id: root
  contentWidth: 420

  Rectangle {
    width: parent.width
    implicitHeight: col.implicitHeight + 28
    radius: Theme.cardRadius
    color: Theme.surfaceContainerHigh

    Column {
      id: col
      x: 14; y: 14
      width: parent.width - 28
      spacing: 12

      Graph {
        width: parent.width
        height: 140
        samples: Sys.historySize
        interval: Sys.historyInterval
        lineWidth: 2
        axes: true
        series: [
          { data: Sys.swapHistory, color: Theme.swapColor, fill: false },
          { data: Sys.memHistory, color: Theme.memColor, fill: false },
          { data: Sys.loadHistory, color: Theme.loadColor, fill: false },
          { data: Sys.cpuHistory, color: Theme.cpuColor, fill: true },
        ]
      }

      GridLayout {
        width: parent.width
        columns: 2
        columnSpacing: 8
        rowSpacing: 8
        Repeater {
          model: [
            { color: Theme.cpuColor, label: "CPU · % of all cores", value: `${Sys.cpuUsage}%` },
            { color: Theme.loadColor, label: `Load · % of ${Sys.cores} cores`, value: `${Sys.load} (${Math.round(100 * Number(Sys.load) / Sys.cores)}%)` },
            { color: Theme.memColor, label: "Memory · % used", value: `${(Sys.memTotalGiB - Sys.memAvailGiB).toFixed(1)} / ${Sys.memTotalGiB.toFixed(1)} GiB (${Sys.memUsedPct}%)` },
            { color: Theme.swapColor, label: "Swap · % used", value: `${Sys.swapUsedGiB.toFixed(1)} / ${Sys.swapTotalGiB.toFixed(1)} GiB (${Sys.swapUsedPct}%)` },
          ]
          delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            spacing: 8
            Rectangle { Layout.preferredWidth: 4; Layout.preferredHeight: 28; radius: 2; color: parent.modelData.color }
            Column {
              Layout.fillWidth: true
              StyledText { text: parent.parent.modelData.label; color: Theme.subtext; font.pixelSize: Theme.fontSizeSmall - 1 }
              StyledText { text: parent.parent.modelData.value; font.bold: true }
            }
          }
        }
      }
    }
  }
}
