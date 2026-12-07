import QtQuick

Text {
  color: Theme.text
  font.family: Theme.font
  font.pixelSize: Theme.fontSize
  font.features: ({ "tnum": 1 })   // tabular digits
  verticalAlignment: Text.AlignVCenter
  renderType: Text.NativeRendering
  Behavior on color { CAnim {} }
}
