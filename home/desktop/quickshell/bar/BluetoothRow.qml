import QtQuick

// Connected → disconnect; paired → connect; new → pair (then connect).
// Connected headsets get a headset (mic) profile switch.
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
  // connected audio device with both kinds of profile: headset (mic) mode switch
  readonly property var card: modelData.connected ? Audio.btCard(modelData.address) : null
  trailing: IconButton {
    visible: root.card !== null && root.card.headset >= 0 && root.card.a2dp >= 0
    size: 28
    icon: "headset_mic"
    checked: root.card?.inHeadset ?? false
    onClicked: Audio.setHeadsetProfile(root.modelData.address, !checked)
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
