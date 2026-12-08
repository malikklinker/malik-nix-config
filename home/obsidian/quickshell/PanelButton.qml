import QtQuick
import QtQuick.Controls as Controls

Controls.Button {
  id: root
  implicitHeight: 32
  contentItem: Text {
    text: root.text
    color: root.enabled ? Theme.text : Theme.muted
    font.family: Theme.uiFont
    font.pixelSize: 12
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
  }
  background: Rectangle {
    radius: 8
    color: root.hovered ? Theme.alpha(Theme.text, 0.12) : Theme.surfaceGlass
    border.color: root.activeFocus ? Theme.accent : Theme.glassBorder
    border.width: 1
  }
}
