import QtQuick

Popout {
  id: root
  contentWidth: 360

  Card {
    icon: Audio.icon
    title: "Sound"
    subtitle: Audio.sink?.description ?? "No output"
    checked: !Audio.muted
    iconClickable: true
    onIconClicked: Audio.toggleMute()
    Slider {
      width: parent.width
      icon: Audio.icon
      value: Audio.volume
      dimmed: Audio.muted
      onMoved: v => Audio.setVolume(v)
      onIconClicked: Audio.toggleMute()
    }
    Item { width: 1; height: 6; visible: Audio.sinks.length > 1 }
    Repeater {
      model: Audio.sinks.length > 1 ? Audio.sinks : []
      ListRow {
        required property var modelData
        icon: Audio.sinkIcon(modelData)
        text: modelData.description || modelData.nickname || modelData.name
        selected: modelData === Audio.sink
        onClicked: Audio.setSink(modelData)
      }
    }
  }

  Card {
    icon: Audio.micIcon
    title: "Microphone"
    subtitle: Audio.source?.description ?? "No input"
    checked: !Audio.micMuted
    iconClickable: true
    onIconClicked: Audio.toggleMic()
    Slider {
      width: parent.width
      icon: Audio.micIcon
      value: Audio.micVolume
      dimmed: Audio.micMuted
      onMoved: v => Audio.setMicVolume(v)
      onIconClicked: Audio.toggleMic()
    }
    Item { width: 1; height: 6; visible: Audio.sources.length > 1 }
    Repeater {
      model: Audio.sources.length > 1 ? Audio.sources : []
      ListRow {
        required property var modelData
        icon: Audio.sourceIcon(modelData)
        text: modelData.description || modelData.nickname || modelData.name
        selected: modelData === Audio.source
        onClicked: Audio.setSource(modelData)
      }
    }
  }

  Card {
    icon: Sys.backlightIcon
    title: "Brightness"
    checked: true
    Slider {
      width: parent.width
      icon: Sys.backlightIcon
      value: Sys.backlight / 100
      onMoved: v => Sys.setBacklight(Math.round(v * 100))
    }
  }
}
