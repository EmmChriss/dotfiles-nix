import QtQuick
import QtQuick.Layouts

// System details. CPU, MEM, IO and NET: labelled round gauges of the current
// values, each section expanding to a 15 min history graph (the gauges are
// colored like the graph's series, so they double as its legend). FS: a gauge
// per watched mount, no graph.
Popout {
  id: root
  contentWidth: 420

  onOpenChanged: if (open) Sys.refreshStorage()

  // which graphs are open (cpu / mem / io / net); kept while the bar runs
  property var expanded: ({})
  function toggle(key: string) {
    const e = Object.assign({}, expanded);
    e[key] = !e[key];
    expanded = e;
  }

  // rate graphs: scale = 15 min peak rounded up to a power of 2 (at least 64 KiB/s),
  // so the quarter gridlines stay round numbers; the gauges' arcs use the same scale
  function peakOf(lists: var): real { return Math.max(0, ...lists.map(l => Math.max(0, ...l))); }
  function rateTop(peak: real): real { return Math.pow(2, Math.ceil(Math.log2(Math.max(65536, peak)))); }
  readonly property real ioPeak: peakOf([Sys.ioReadHistory, Sys.ioWriteHistory, [Sys.ioRead, Sys.ioWrite]])
  readonly property real netPeak: peakOf([Sys.netRxHistory, Sys.netTxHistory, [Sys.netRx, Sys.netTx]])
  readonly property real ioTop: rateTop(ioPeak)
  readonly property real netTop: rateTop(netPeak)

  // gauge: ring (value 0..1, text inside: `text()` or the %) + label + detail.
  // Entries are { color, label, value, text?, detail }; color may be a function,
  // value / text / detail are functions (evaluated in the bindings, so constant
  // lists keep their delegates while the values update)
  component Gauge: RowLayout {
    required property var modelData
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    spacing: 8
    Ring {
      size: 40
      thickness: 4
      color: typeof parent.modelData.color === "function" ? parent.modelData.color() : parent.modelData.color
      value: parent.modelData.value()
      text: parent.modelData.text ? parent.modelData.text() : `${Math.round(value * 100)}%`
    }
    Column {
      Layout.fillWidth: true
      StyledText {
        width: parent.width
        text: parent.parent.modelData.label
        font.pixelSize: Theme.fontSizeSmall
        font.bold: true
        elide: Text.ElideRight
      }
      StyledText {
        width: parent.width
        text: parent.parent.modelData.detail()
        color: Theme.subtext
        font.pixelSize: Theme.fontSizeSmall - 1
        elide: Text.ElideRight
      }
    }
  }

  // section: short title line (with a chevron when there's a graph) above the
  // gauge grid; clicking the header expands the graph, only built while shown
  component Metric: Section {
    id: sec
    property string title
    property var gauges: []
    property int columns: 2
    property Component graph: null
    property bool expanded: false
    signal toggled()
    spacing: 10

    Item {
      width: parent.width
      implicitHeight: head.implicitHeight
      Rectangle {
        anchors.fill: parent
        anchors.margins: -6
        radius: 12
        color: sec.graph && headMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
        Behavior on color { CAnim {} }
      }
      ColumnLayout {
        id: head
        width: parent.width
        spacing: 6
        RowLayout {
          Layout.fillWidth: true
          StyledText {
            Layout.fillWidth: true
            text: sec.title
            color: Theme.subtext
            font.pixelSize: Theme.fontSizeSmall - 1
            font.bold: true
            font.letterSpacing: 0.5
          }
          Icon {
            visible: sec.graph !== null
            name: sec.expanded ? "expand_less" : "expand_more"
            size: 16
            color: Theme.subtext
          }
        }
        GridLayout {
          Layout.fillWidth: true
          columns: sec.columns
          columnSpacing: 10
          rowSpacing: 8
          Repeater {
            model: sec.gauges
            delegate: Gauge {}
          }
        }
      }
      MouseArea {
        id: headMouse
        anchors.fill: parent
        anchors.margins: -6
        enabled: sec.graph !== null
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: sec.toggled()
      }
    }

    Loader {
      width: parent.width
      active: sec.graph !== null && sec.expanded
      visible: active
      sourceComponent: sec.graph
    }
  }

  // usage (left axis, %) and load (right axis, in load units: 100 % = all cores)
  Metric {
    title: "CPU"
    expanded: root.expanded.cpu ?? false
    onToggled: root.toggle("cpu")
    gauges: [
      { color: Theme.cpuColor, label: "Usage", value: () => Sys.cpuUsage / 100, detail: () => "all cores" },
      { color: Theme.loadColor, label: "Load", value: () => Number(Sys.load) / Sys.cores, detail: () => `${Sys.load} of ${Sys.cores}` },
    ]
    graph: Component {
      Graph {
        height: 110
        samples: Sys.historySize
        interval: Sys.historyInterval
        lineWidth: 2
        axes: true
        rightLabel: f => `${+(f * Sys.cores).toFixed(1)}`
        series: [
          { data: Sys.loadHistory, color: Theme.loadColor, fill: false },
          { data: Sys.cpuHistory, color: Theme.cpuColor, fill: true },
        ]
      }
    }
  }

  // available RAM (MemAvailable) and, stacked on it, free swap, in GiB; the axis
  // tops out at RAM + swap size rounded up to a multiple of 4, so the quarter
  // gridlines land on whole numbers
  Metric {
    title: "MEM"
    expanded: root.expanded.mem ?? false
    onToggled: root.toggle("mem")
    gauges: [
      { color: Theme.memColor, label: "RAM free", value: () => Sys.memTotalGiB > 0 ? Sys.memAvailGiB / Sys.memTotalGiB : 0, detail: () => `${Sys.memAvailGiB.toFixed(1)} of ${Sys.memTotalGiB.toFixed(1)} GiB` },
      { color: Theme.swapColor, label: "Swap free", value: () => Sys.swapTotalGiB > 0 ? Sys.swapFreeGiB / Sys.swapTotalGiB : 0, detail: () => `${Sys.swapFreeGiB.toFixed(1)} of ${Sys.swapTotalGiB.toFixed(1)} GiB` },
    ]
    graph: Component {
      Graph {
        readonly property real axisTop: Math.max(4, Math.ceil((Sys.memTotalGiB + Sys.swapTotalGiB) / 4) * 4)
        height: 110
        samples: Sys.historySize
        interval: Sys.historyInterval
        lineWidth: 2
        axes: true
        max: axisTop
        label: f => `${+(f * axisTop).toFixed(1)}G`
        series: [
          { data: Sys.memHistory, color: Theme.memColor, fill: true },
          { data: Sys.swapHistory, color: Theme.swapColor, fill: true, stack: true },
        ]
      }
    }
  }

  // disk throughput (whole disks)
  Metric {
    title: "IO"
    expanded: root.expanded.io ?? false
    onToggled: root.toggle("io")
    gauges: [
      { color: Theme.ioReadColor, label: "Read", value: () => Sys.ioRead / root.ioTop, text: () => Sys.fmtRate(Sys.ioRead), detail: () => `peak ${Sys.fmtRate(root.ioPeak)}/s` },
      { color: Theme.ioWriteColor, label: "Write", value: () => Sys.ioWrite / root.ioTop, text: () => Sys.fmtRate(Sys.ioWrite), detail: () => `peak ${Sys.fmtRate(root.ioPeak)}/s` },
    ]
    graph: Component {
      Graph {
        height: 110
        samples: Sys.historySize
        interval: Sys.historyInterval
        lineWidth: 2
        axes: true
        max: root.ioTop
        label: f => `${Sys.fmtRate(f * root.ioTop)}`
        series: [
          { data: Sys.ioWriteHistory, color: Theme.ioWriteColor, fill: false },
          { data: Sys.ioReadHistory, color: Theme.ioReadColor, fill: true },
        ]
      }
    }
  }

  // network throughput (wired + wifi)
  Metric {
    title: "NET"
    expanded: root.expanded.net ?? false
    onToggled: root.toggle("net")
    gauges: [
      { color: Theme.netRxColor, label: "Down", value: () => Sys.netRx / root.netTop, text: () => Sys.fmtRate(Sys.netRx), detail: () => `peak ${Sys.fmtRate(root.netPeak)}/s` },
      { color: Theme.netTxColor, label: "Up", value: () => Sys.netTx / root.netTop, text: () => Sys.fmtRate(Sys.netTx), detail: () => `peak ${Sys.fmtRate(root.netPeak)}/s` },
    ]
    graph: Component {
      Graph {
        height: 110
        samples: Sys.historySize
        interval: Sys.historyInterval
        lineWidth: 2
        axes: true
        max: root.netTop
        label: f => `${Sys.fmtRate(f * root.netTop)}`
        series: [
          { data: Sys.netTxHistory, color: Theme.netTxColor, fill: false },
          { data: Sys.netRxHistory, color: Theme.netRxColor, fill: true },
        ]
      }
    }
  }

  // watched mounts (Theme.storageMounts): used %, free space, colored by the mount's
  // warning / critical thresholds; as many per row as
  // fit (~110 px each), balanced over the rows
  Metric {
    readonly property int fit: Math.max(2, Math.min(4, Math.floor((width - 28) / 110)))
    readonly property int rows: Math.ceil(Sys.storage.length / fit)
    visible: Sys.storage.length > 0
    title: "FS"
    columns: Math.max(1, Math.ceil(Sys.storage.length / Math.max(1, rows)))
    gauges: Sys.storage.map(m => ({
      color: Theme.severity(m.isCritical, m.isWarning, Theme.primary),
      label: m.path,
      value: () => m.usedPct / 100,
      detail: () => `${Sys.fmtBytes(m.avail)} free`,
    }))
  }
}
