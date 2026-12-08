pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls

Column {
  id: root
  required property string label
  required property real value
  property int minimum: 0
  property int maximum: 100
  property string suffix: "%"
  property bool available: true
  property bool snap: false
  property var valueLabels: []
  signal committed(int amount)
  spacing: 6

  Row {
    width: parent.width
    Text {
      width: parent.width * 0.65
      text: root.label
      color: root.available ? Theme.text : Theme.muted
      font.pixelSize: 12
      font.family: Theme.uiFont
    }
    Text {
      width: parent.width * 0.35
      horizontalAlignment: Text.AlignRight
      text: root.available ? (root.valueLabels[Math.round(slider.value)] ?? Math.round(slider.value) + root.suffix) : "Unavailable"
      color: root.available ? Theme.subtext : Theme.muted
      font.pixelSize: 11
      font.family: Theme.monoFont
    }
  }

  Controls.Slider {
    id: slider
    width: parent.width
    height: 24
    from: root.minimum
    to: root.maximum
    stepSize: 1
    snapMode: root.snap ? Controls.Slider.SnapAlways : Controls.Slider.NoSnap
    enabled: root.available
    Accessible.name: root.label
    onMoved: commitTimer.restart()
    Binding {
      target: slider
      property: "value"
      value: root.value
      when: !slider.pressed && !commitTimer.running
      restoreMode: Binding.RestoreNone
    }
    background: Rectangle {
      x: slider.leftPadding
      y: slider.topPadding + slider.availableHeight / 2 - height / 2
      width: slider.availableWidth
      height: 5
      radius: 3
      color: Theme.alpha(Theme.text, 0.12)
      Rectangle {
        width: slider.visualPosition * parent.width
        height: parent.height
        radius: 3
        color: slider.enabled ? Theme.accent : Theme.muted
      }
    }
    handle: Rectangle {
      x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
      y: slider.topPadding + slider.availableHeight / 2 - height / 2
      width: 14
      height: 14
      radius: 7
      color: slider.pressed ? Theme.text : Theme.accent
      border.width: 2
      border.color: Theme.background
    }
  }
  Timer {
    id: commitTimer
    interval: 120
    onTriggered: root.committed(Math.round(slider.value))
  }
}
