import QtQuick

// Material Symbols Rounded glyph by ligature name (e.g. "wifi").
Text {
  id: root
  property string name
  property real size: 18
  property bool filled: false

  text: name
  width: size
  height: size
  renderType: Text.NativeRendering
  color: Theme.text
  font.family: Theme.iconFont
  font.pixelSize: size
  font.hintingPreference: Font.PreferNoHinting
  font.variableAxes: ({ "FILL": filled ? 1 : 0, "GRAD": -25, "opsz": 24, "wght": 400 })
  horizontalAlignment: Text.AlignHCenter
  verticalAlignment: Text.AlignVCenter
  Behavior on color { CAnim {} }
}
