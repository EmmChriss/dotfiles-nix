import QtQuick
import QtQuick.Layouts

// Text with a fixed slot width (measured from `sample`) so a pill doesn't
// resize when e.g. a percentage gains a digit.
StyledText {
  id: root
  property string sample: "100%"
  horizontalAlignment: Text.AlignLeft
  width: Math.ceil(Math.max(metrics.advanceWidth, 1))
  Layout.preferredWidth: width
  TextMetrics {
    id: metrics
    font: root.font
    text: root.sample
  }
}
