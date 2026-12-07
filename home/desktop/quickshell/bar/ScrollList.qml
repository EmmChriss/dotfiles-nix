import QtQuick

import Quickshell

// Height-capped scrolling list with a thin scroll indicator.
// `items` come in their preferred order, but while the pointer is over the list
// that order is frozen (new items go to the end, gone ones drop out), so a rescan
// can't move a row out from under the cursor. Rows are diffed by ScriptModel, so
// delegates survive updates.
ListView {
  id: list
  property int maxHeight: 240
  property var items: []
  property var keyOf: x => x
  property var frozenKeys: null
  readonly property var shown: frozenKeys === null ? items : stableOrder(items, frozenKeys)

  function stableOrder(xs, keys) {
    const rank = new Map(keys.map((k, i) => [k, i]));
    const known = xs.filter(x => rank.has(keyOf(x))).sort((a, b) => rank.get(keyOf(a)) - rank.get(keyOf(b)));
    return known.concat(xs.filter(x => !rank.has(keyOf(x))));
  }

  model: ScriptModel { values: list.shown }
  HoverHandler {
    onHoveredChanged: list.frozenKeys = hovered ? list.shown.map(list.keyOf) : null
  }
  width: parent ? parent.width : 0
  height: Math.min(contentHeight, maxHeight)
  clip: true
  spacing: 2
  boundsBehavior: Flickable.StopAtBounds

  Rectangle {
    visible: list.contentHeight > list.height
    anchors.right: parent.right
    y: list.visibleArea.yPosition * list.height
    width: 3
    height: list.visibleArea.heightRatio * list.height
    radius: 1.5
    color: Theme.alpha(Theme.text, 0.3)
  }
}
