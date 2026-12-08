pragma ComponentBehavior: Bound

import QtQuick

Item {
  id: root

  required property string label
  property bool selected: false
  property bool occupied: false
  property bool urgent: false
  signal activated()

  implicitWidth: selected ? 26 : 16
  implicitHeight: 24

  Behavior on implicitWidth {
    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
  }

  Rectangle {
    anchors.centerIn: parent
    width: root.selected ? 22 : (root.occupied ? 8 : 6)
    height: root.selected ? 8 : (root.occupied ? 8 : 6)
    radius: 4
    color: root.urgent ? Theme.red
      : root.selected ? Theme.accent
      : root.occupied ? Theme.alpha(Theme.text, 0.78)
      : pointer.containsMouse ? Theme.alpha(Theme.text, 0.45)
      : Theme.alpha(Theme.text, 0.22)

    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 150 } }
  }

  MouseArea {
    id: pointer
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.activated()
  }
}
