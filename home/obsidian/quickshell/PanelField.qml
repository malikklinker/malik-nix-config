import QtQuick
import QtQuick.Controls as Controls

Controls.TextField {
  id: root
  implicitHeight: 34
  color: Theme.text
  placeholderTextColor: Theme.muted
  selectionColor: Theme.accent
  selectedTextColor: Theme.background
  font.family: Theme.uiFont
  font.pixelSize: 12
  leftPadding: 10
  rightPadding: 10
  background: Rectangle {
    radius: 8
    color: Theme.surfaceGlass
    border.color: root.activeFocus ? Theme.accent : Theme.glassBorder
    border.width: 1
  }
}
