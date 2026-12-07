import QtQuick
import Quickshell.Networking

// One Wi-Fi network. Unknown secured networks ask for a password through the
// popup's single password field (requestPassword), not inline, so a rescan that
// reorders the list can't close it.
ListRow {
  id: root
  required property var modelData
  property bool pending: false        // this network's password field is open
  property string failure: ""
  signal requestPassword(var network)

  icon: Net.signalIcon(modelData.signalStrength)
  text: modelData.name
  detail: failure ? failure
        : modelData.connected ? (Net.ipOf(Net.wifi) || "Connected")
        : modelData.stateChanging ? "Connecting…" : ""
  trailingIcon: pending ? "key" : !modelData.known && Net.secured(modelData) ? "lock" : ""
  selected: modelData.connected || pending

  onClicked: {
    if (modelData.connected) modelData.disconnect();
    else if (modelData.known || !Net.secured(modelData)) modelData.connect();
    else root.requestPassword(modelData);
  }

  Connections {
    target: root.modelData
    function onConnectionFailed(reason) {
      root.failure = ConnectionFailReason.toString(reason);
      failureClear.restart();
    }
  }
  Timer { id: failureClear; interval: 5000; onTriggered: root.failure = "" }
}
