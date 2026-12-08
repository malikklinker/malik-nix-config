pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls

Controls.ComboBox {
  id: root
  implicitHeight: 32
  contentItem: Text {
    text: root.displayText
    color: Theme.text
    leftPadding: 10
    rightPadding: 24
    font.family: Theme.uiFont
    font.pixelSize: 12
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
  }
  background: Rectangle {
    radius: 8
    color: Theme.surfaceGlass
    border.color: root.activeFocus ? Theme.accent : Theme.glassBorder
    border.width: 1
  }
  indicator: Text {
    x: root.width - width - 8
    anchors.verticalCenter: parent.verticalCenter
    text: "▾"
    color: Theme.subtext
  }
  delegate: Controls.ItemDelegate {
    required property int index
    required property string modelData
    width: root.width
    text: modelData
    contentItem: Text { text: parent.text; color: Theme.text; font.family: Theme.uiFont; font.pixelSize: 12 }
    background: Rectangle { radius: 6; color: parent.hovered ? Theme.alpha(Theme.text, 0.10) : "transparent" }
  }
  popup: Controls.Popup {
    y: root.height + 4
    width: root.width
    padding: 4
    implicitHeight: contentItem.implicitHeight + 8
    contentItem: ListView {
      clip: true
      implicitHeight: contentHeight
      model: root.popup.visible ? root.delegateModel : null
      currentIndex: root.highlightedIndex
    }
    background: Rectangle { radius: 10; color: Theme.glassHeavy; border.color: Theme.glassBorder; border.width: 1 }
  }
}
