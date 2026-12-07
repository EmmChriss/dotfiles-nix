import QtQuick

// Connected → disconnect; paired → connect; new → pair (then connect).
ListRow {
  id: root
  required property var modelData
  icon: Net.deviceIcon(modelData)
  text: modelData.name || modelData.address
  detail: modelData.pairing ? "Pairing…"
        : modelData.connected ? (modelData.batteryAvailable ? `${Math.round(modelData.battery * 100)}%` : "Connected")
        : modelData.paired ? "Paired" : ""
  selected: modelData.connected
  onClicked: {
    if (modelData.connected) modelData.disconnect();
    else if (modelData.paired) modelData.connect();
    else { connectAfterPair = true; modelData.pair(); }
  }
  property bool connectAfterPair: false
  Connections {
    target: root.modelData
    function onPairedChanged() {
      if (root.connectAfterPair && root.modelData.paired) {
        root.connectAfterPair = false;
        root.modelData.trusted = true;
        root.modelData.connect();
      }
    }
  }
}
