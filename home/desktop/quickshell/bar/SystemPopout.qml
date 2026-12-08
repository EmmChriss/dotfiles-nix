import QtQuick
import QtQuick.Layouts

// Bigger version of the system pill's graph, with current values; storage below.
Popout {
  id: root
  contentWidth: 420

  onOpenChanged: if (open) Sys.refreshStorage()

  Section {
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
        // constant list (values are functions, evaluated in the delegate), so the
        // delegates aren't recreated on every sample
        model: [
          { color: Theme.cpuColor, label: () => "CPU · % of all cores", value: () => `${Sys.cpuUsage}%` },
          { color: Theme.loadColor, label: () => `Load · % of ${Sys.cores} cores`, value: () => `${Sys.load} (${Math.round(100 * Number(Sys.load) / Sys.cores)}%)` },
          { color: Theme.memColor, label: () => "Memory · % used", value: () => `${(Sys.memTotalGiB - Sys.memAvailGiB).toFixed(1)} / ${Sys.memTotalGiB.toFixed(1)} GiB (${Sys.memUsedPct}%)` },
          { color: Theme.swapColor, label: () => "Swap · % used", value: () => `${Sys.swapUsedGiB.toFixed(1)} / ${Sys.swapTotalGiB.toFixed(1)} GiB (${Sys.swapUsedPct}%)` },
        ]
        delegate: RowLayout {
          id: legend
          required property var modelData
          Layout.fillWidth: true
          Layout.preferredWidth: 1
          spacing: 8
          Rectangle { Layout.preferredWidth: 4; Layout.preferredHeight: 28; radius: 2; color: legend.modelData.color }
          Column {
            Layout.fillWidth: true
            StyledText { text: legend.modelData.label(); color: Theme.subtext; font.pixelSize: Theme.fontSizeSmall - 1 }
            StyledText { text: legend.modelData.value(); font.bold: true }
          }
        }
      }
    }
  }

  Section {
    visible: Sys.storage.length > 0
    spacing: 12

    StyledText { text: "Storage"; font.bold: true }

    Repeater {
      model: Sys.storage
      RowLayout {
        id: mount
        required property var modelData
        readonly property color tone: Theme.severity(modelData.isCritical, modelData.isLow, Theme.primary)
        width: parent.width
        spacing: 10
        Icon {
          name: "hard_drive"
          filled: mount.modelData.isLow
          color: mount.modelData.isLow ? mount.tone : Theme.text
        }
        Column {
          Layout.fillWidth: true
          spacing: 4
          RowLayout {
            width: parent.width
            StyledText { Layout.fillWidth: true; text: mount.modelData.path; elide: Text.ElideRight }
            StyledText {
              text: `${Sys.fmtBytes(mount.modelData.avail)} free of ${Sys.fmtBytes(mount.modelData.size)}`
              color: mount.modelData.isLow ? mount.tone : Theme.subtext
              font.pixelSize: Theme.fontSizeSmall
            }
          }
          ProgressBar {
            width: parent.width
            value: mount.modelData.size > 0 ? 1 - mount.modelData.avail / mount.modelData.size : 0
            fillColor: mount.tone
          }
        }
      }
    }
  }
}
