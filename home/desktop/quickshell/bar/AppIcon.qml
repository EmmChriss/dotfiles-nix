import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// Window/app icon in the bar's color scheme: a title rule glyph (Theme.windowRules,
// like waybar's window-rewrite) or the app's desktop-entry icon tinted
// monochrome; letter as last resort.
Item {
  id: root
  property string appId
  property string title
  property int size: 16
  property color tint: Theme.text

  readonly property string glyph: Theme.windowRule(title, appId)?.glyph ?? ""
  readonly property var entry: appId ? DesktopEntries.heuristicLookup(appId) : null
  readonly property string path: appId && !glyph ? Quickshell.iconPath(entry?.icon || appId, true) : ""

  implicitWidth: size
  implicitHeight: size

  StyledText {
    anchors.centerIn: parent
    visible: root.glyph !== ""
    text: root.glyph
    color: root.tint
    font.family: Theme.glyphFont
    font.pixelSize: root.size
  }

  IconImage {
    id: img
    anchors.fill: parent
    visible: root.glyph === "" && status === Image.Ready
    source: root.path
    asynchronous: true
    layer.enabled: true
    // colorization only sets hue/saturation and keeps the pixel's lightness, so
    // lightness comes from brightness: lifted for a light tint, pushed down for a
    // dark one (the ink color on the active workspace indicator)
    layer.effect: MultiEffect {
      saturation: -1
      colorization: 1
      colorizationColor: root.tint
      brightness: root.tint.hslLightness < 0.5 ? -0.8 : 0.35
      contrast: 0.6
    }
  }

  StyledText {
    anchors.centerIn: parent
    visible: root.glyph === "" && img.status !== Image.Ready
    text: (root.entry?.name || root.appId || "?").charAt(0).toUpperCase()
    color: root.tint
    font.pixelSize: root.size * 0.75
    font.bold: true
  }
}
