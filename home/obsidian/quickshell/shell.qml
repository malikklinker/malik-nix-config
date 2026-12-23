pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

PanelWindow {
  id: barWindow

  anchors {
    top: true
    left: true
    right: true
  }

  margins.top: 6
  implicitHeight: 36
  exclusiveZone: 36
  color: "transparent"

  // Centered Dynamic Island pill
  Rectangle {
    id: island
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.verticalCenter: parent.verticalCenter
    height: 36
    width: islandRow.implicitWidth + 24
    radius: 18
    color: Theme.glass
    border.width: 1
    border.color: Theme.glassBorder

    Behavior on width {
      NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    RowLayout {
      id: islandRow
      anchors.centerIn: parent
      spacing: 10

      AmbientCenter {}

      Loader {
        source: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") !== ""
          ? "HyprlandWorkspaces.qml"
          : ""
      }

      Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 14
        color: Theme.glassBorder
      }

      Text {
        color: Theme.text
        font.pixelSize: 12
        font.weight: Font.Medium
        font.family: Theme.uiFont
        text: Qt.formatDateTime(clock.date, "ddd MMM d · h:mm")
      }

      SystemClock {
        id: clock
        precision: SystemClock.Minutes
      }

      Rectangle {
        Layout.preferredWidth: 1
        Layout.preferredHeight: 14
        color: Theme.glassBorder
      }

      VolumeControl {}
      HardwareControl {}

      Text {
        text: {
          const battery = UPower.displayDevice
          if (!battery.ready) return "--%"
          const percentage = battery.state === UPowerDeviceState.FullyCharged && battery.percentage >= 0.99
            ? 100 : Math.round(battery.percentage * 100)
          return `${Math.max(0, Math.min(100, percentage))}%`
        }
        color: Theme.subtext
        font.pixelSize: 11
        font.family: Theme.monoFont
      }

      Rectangle {
        id: powerButton
        Layout.preferredWidth: 26
        Layout.preferredHeight: 26
        radius: 13
        color: powerMouse.containsMouse || powerMenu.visible ? Theme.alpha(Theme.text, 0.10) : "transparent"

        Text {
          anchors.centerIn: parent
          text: "⏻"
          color: powerMouse.containsMouse ? Theme.red : Theme.subtext
          font.pixelSize: 14
          font.family: Theme.monoFont
          Behavior on color { ColorAnimation { duration: 120 } }
        }

        MouseArea {
          id: powerMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            powerMenu.confirmAction = ""
            powerMenu.visible = !powerMenu.visible
          }
        }
      }

      PopupWindow {
        id: powerMenu
        property string confirmAction: ""

        anchor.item: powerButton
        anchor.edges: Edges.Bottom | Edges.Right
        anchor.gravity: Edges.Bottom | Edges.Left
        implicitWidth: 196
        implicitHeight: menuColumn.implicitHeight + 20
        color: "transparent"
        visible: false
        grabFocus: true

        Rectangle {
          anchors.fill: parent
          radius: 14
          color: Theme.glassHeavy
          border.width: 1
          border.color: Theme.glassBorder

          Column {
            id: menuColumn
            anchors.fill: parent
            anchors.margins: 10
            spacing: 4

            Text {
              visible: powerMenu.confirmAction !== ""
              width: parent.width
              height: visible ? 28 : 0
              verticalAlignment: Text.AlignVCenter
              leftPadding: 10
              text: `Confirm ${powerMenu.confirmAction}?`
              color: Theme.accent
              font.pixelSize: 12
              font.weight: Font.Medium
              font.family: Theme.uiFont
            }

            Repeater {
              model: powerMenu.confirmAction === ""
                ? ["OS Updates…", "Lock", "Suspend", "Restart…", "Shut down…"]
                : ["Cancel", `Confirm ${powerMenu.confirmAction}`]

              delegate: Rectangle {
                id: actionButton
                required property string modelData
                width: menuColumn.width
                height: 32
                radius: 8
                color: actionMouse.containsMouse ? Theme.alpha(Theme.text, 0.08) : "transparent"

                Text {
                  anchors.fill: parent
                  anchors.leftMargin: 10
                  verticalAlignment: Text.AlignVCenter
                  text: actionButton.modelData
                  color: actionButton.modelData.startsWith("Confirm") ? Theme.red : Theme.text
                  font.pixelSize: 12
                  font.family: Theme.uiFont
                }

                MouseArea {
                  id: actionMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    if (powerMenu.confirmAction !== "") {
                      if (actionButton.modelData === "Cancel") {
                        powerMenu.confirmAction = ""
                        return
                      }
                      Quickshell.execDetached(["systemctl", powerMenu.confirmAction === "Restart" ? "reboot" : "poweroff"])
                      powerMenu.visible = false
                      powerMenu.confirmAction = ""
                    } else if (actionButton.modelData === "OS Updates…") {
                      Quickshell.execDetached(["os-update", "--window"])
                      powerMenu.visible = false
                    } else if (actionButton.modelData === "Restart…") {
                      powerMenu.confirmAction = "Restart"
                    } else if (actionButton.modelData === "Shut down…") {
                      powerMenu.confirmAction = "Shut down"
                    } else {
                      Quickshell.execDetached(actionButton.modelData === "Lock"
                        ? ["hyprlock"]
                        : ["systemctl", "suspend"])
                      powerMenu.visible = false
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
