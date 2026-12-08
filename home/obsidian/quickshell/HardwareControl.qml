pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

Rectangle {
  id: root
  implicitWidth: caption.implicitWidth + 12
  implicitHeight: 26
  radius: 13
  color: pointer.containsMouse || popup.visible || connections.visible ? Theme.alpha(Theme.text, 0.10) : "transparent"
  property var state: ({screen: null, keyboard: null, profile: null, themeSync: true})
  property string errorMessage: ""
  property var pending: []

  function refresh() {
    if (!snapshot.running && !action.running) snapshot.running = true
  }
  function execute(verb, value) {
    if (verb === "screen" || verb === "keyboard")
      state = Object.assign({}, state, { [verb]: Number(value) })
    pending = pending.filter(command => command[0] !== verb).concat([[verb, String(value)]])
    dispatch()
  }
  function dispatch() {
    if (action.running || pending.length === 0) return
    const next = pending[0]
    pending = pending.slice(1)
    errorMessage = ""
    action.command = ["desktop-hardware"].concat(next)
    action.running = true
  }
  Component.onCompleted: refresh()

  IpcHandler {
    target: "hardware"
    function open(): void { connections.visible = false; popup.visible = true; root.refresh() }
    function close(): void { popup.visible = false; connections.visible = false }
  }

  Text {
    id: caption
    anchors.centerIn: parent
    text: root.state.screen === null ? "󰖨 --" : `󰖨 ${root.state.screen}%`
    color: Theme.text
    font.pixelSize: 11
    font.family: Theme.monoFont
  }
  MouseArea {
    id: pointer
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      if (connections.visible) { connections.visible = false; popup.visible = true }
      else popup.visible = !popup.visible
      root.refresh()
    }
    onWheel: wheel => {
      if (wheel.angleDelta.y !== 0) root.execute(wheel.angleDelta.y > 0 ? "screen-up" : "screen-down", "")
    }
  }
  Process {
    id: snapshot
    command: ["desktop-hardware", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          if (!action.running && root.pending.length === 0) root.state = JSON.parse(text)
        }
        catch (error) { root.errorMessage = "Could not read laptop controls." }
      }
    }
    onExited: (code, status) => {
      if (code !== 0) root.errorMessage = "Laptop controls are unavailable."
    }
  }
  Process {
    id: action
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim()) root.errorMessage = text.trim()
      }
    }
    onExited: (code, status) => {
      if (code !== 0 && root.errorMessage === "") root.errorMessage = "Could not apply setting."
      root.refresh()
      root.dispatch()
    }
  }
  Timer {
    interval: popup.visible ? 1500 : 15000
    running: true
    repeat: true
    onTriggered: root.refresh()
  }

  PopupWindow {
    id: popup
    anchor.item: root
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    implicitWidth: 344
    implicitHeight: content.implicitHeight + 36
    color: "transparent"
    grabFocus: true

    Rectangle {
      anchors.fill: parent
      radius: 16
      focus: true
      Keys.onEscapePressed: popup.visible = false
      color: Theme.glassHeavy
      border.color: Theme.glassBorder
      border.width: 1

      ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 18
        spacing: 12

        RowLayout {
          Layout.fillWidth: true
          Text {
            text: "Controls"
            color: Theme.text
            font.pixelSize: 14
            font.weight: Font.DemiBold
            font.family: Theme.uiFont
            Layout.fillWidth: true
          }
          Controls.Button {
            text: "×"
            Accessible.name: "Close controls"
            onClicked: popup.visible = false
            contentItem: Text { text: "×"; color: Theme.subtext; font.pixelSize: 16; horizontalAlignment: Text.AlignHCenter }
            background: Rectangle { radius: 8; color: parent.hovered ? Theme.alpha(Theme.text, 0.10) : "transparent" }
          }
        }
        ControlSlider {
          Layout.fillWidth: true
          label: "Display brightness"
          minimum: 1
          value: root.state.screen ?? 1
          available: root.state.screen !== null
          onCommitted: amount => root.execute("screen", amount)
        }
        ControlSlider {
          Layout.fillWidth: true
          label: "Keyboard lighting"
          maximum: 3
          snap: true
          valueLabels: ["Off", "Low", "Medium", "High"]
          suffix: " / 3"
          value: root.state.keyboard ?? 0
          available: root.state.keyboard !== null
          onCommitted: amount => root.execute("keyboard", amount)
        }
        Controls.CheckBox {
          Layout.fillWidth: true
          text: "Match keyboard to palette"
          checked: root.state.themeSync
          enabled: root.state.keyboard !== null
          onClicked: root.execute("theme-sync", checked ? "on" : "off")
          indicator: Rectangle {
            implicitWidth: 18
            implicitHeight: 18
            radius: 5
            x: 0
            y: (parent.height - height) / 2
            color: parent.checked ? Theme.accent : Theme.surfaceGlass
            border.color: parent.activeFocus ? Theme.text : Theme.glassBorder
            Text { anchors.centerIn: parent; text: "✓"; visible: parent.parent.checked; color: Theme.background; font.pixelSize: 11; font.bold: true }
          }
          contentItem: Text {
            text: parent.text
            leftPadding: 28
            color: Theme.text
            font.pixelSize: 12
            font.family: Theme.uiFont
            verticalAlignment: Text.AlignVCenter
          }
        }
        Text {
          text: "Power profile"
          color: Theme.subtext
          font.pixelSize: 11
          font.family: Theme.uiFont
        }
        RowLayout {
          Layout.fillWidth: true
          spacing: 6
          Repeater {
            model: ["quiet", "balanced", "performance"]
            delegate: Controls.Button {
              id: profileButton
              required property string modelData
              Layout.fillWidth: true
              implicitHeight: 32
              text: modelData.charAt(0).toUpperCase() + modelData.slice(1)
              enabled: root.state.profile !== null
              onClicked: root.execute("profile", modelData)
              contentItem: Text {
                text: profileButton.text
                color: root.state.profile === profileButton.modelData ? Theme.background : Theme.text
                font.pixelSize: 11
                font.weight: root.state.profile === profileButton.modelData ? Font.Medium : Font.Normal
                font.family: Theme.uiFont
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
              }
              background: Rectangle {
                radius: 8
                color: root.state.profile === profileButton.modelData ? Theme.accent : Theme.surfaceGlass
                border.width: 1
                border.color: root.state.profile === profileButton.modelData ? Theme.accent : Theme.glassBorder
              }
            }
          }
        }
        Rectangle {
          Layout.fillWidth: true
          implicitHeight: 1
          color: Theme.glassBorder
        }
        ConnectivityControls {
          Layout.fillWidth: true
          active: popup.visible
          onRequested: mode => {
            popup.visible = false
            connections.mode = mode
            connections.visible = true
          }
        }
        Text {
          Layout.fillWidth: true
          visible: root.errorMessage !== ""
          text: root.errorMessage
          color: Theme.red
          font.pixelSize: 11
          font.family: Theme.uiFont
          wrapMode: Text.WrapAnywhere
        }
      }
    }
  }
  PopupWindow {
    id: connections
    property string mode: "wifi"
    anchor.item: root
    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    implicitWidth: 410
    implicitHeight: Math.min(620, connectionContent.implicitHeight + 36, connections.screen ? connections.screen.height - 60 : 620)
    color: "transparent"
    grabFocus: true

    function back() { visible = false; popup.visible = true }
    Rectangle {
      anchors.fill: parent
      radius: 16
      color: Theme.glassHeavy
      border.color: Theme.glassBorder
      border.width: 1
      focus: true
      Keys.onEscapePressed: connections.back()
      Controls.ScrollView {
        anchors.fill: parent
        anchors.margins: 18
        contentWidth: availableWidth
        clip: true
        ColumnLayout {
          id: connectionContent
          width: parent.width
          spacing: 12
          RowLayout {
            Layout.fillWidth: true
            PanelButton { text: "‹ Back"; onClicked: connections.back() }
            Text {
              Layout.fillWidth: true
              text: connections.mode === "wifi" ? "Wi-Fi" : "Bluetooth"
              color: Theme.text
              font.family: Theme.uiFont
              font.pixelSize: 14
              font.weight: Font.DemiBold
            }
            PanelButton { text: "×"; Accessible.name: "Close connections"; onClicked: connections.visible = false }
          }
          WifiPanel {
            Layout.fillWidth: true
            visible: connections.mode === "wifi"
            active: visible && connections.visible
          }
          BluetoothPanel {
            Layout.fillWidth: true
            visible: connections.mode === "bluetooth"
            active: visible && connections.visible
          }
        }
      }
    }
  }
}
