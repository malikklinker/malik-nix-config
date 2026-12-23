pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.Greetd
import Quickshell.Services.UPower
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

ShellRoot {
  id: root

  readonly property bool previewMode: !Greetd.available
  readonly property var sessions: [
    {
      name: "Hyprland (UWSM)",
      command: ["uwsm", "start", "--", "hyprland-uwsm.desktop"]
    },
    {
      name: "Hyprland",
      command: ["start-hyprland"]
    }
  ]

  property int sessionIndex: 0
  property bool busy: false
  property string errorMessage: ""
  property string promptText: "Password"
  property bool echoResponse: false
  property string pendingPassword: ""
  property string confirmPowerAction: ""
  property string currentUser: "malikk"
  property int shakeNonce: 0

  SystemClock {
    id: clock
    precision: SystemClock.Seconds
  }

  function submitAuth(usernameText, passwordText) {
    if (root.busy)
      return

    const user = usernameText.trim()
    if (user === "") {
      root.errorMessage = "Enter a username"
      root.shakeNonce += 1
      return
    }

    root.currentUser = user

    if (root.previewMode) {
      if (passwordText === "") {
        root.errorMessage = "Enter a password to test"
        root.shakeNonce += 1
      } else {
        root.errorMessage = "Preview mode — press Esc to close"
      }
      return
    }

    root.errorMessage = ""
    root.busy = true

    if (Greetd.state === GreetdState.Authenticating) {
      Greetd.respond(passwordText)
    } else if (Greetd.state === GreetdState.ReadyToLaunch) {
      Greetd.launch(root.sessions[root.sessionIndex].command, [], true)
    } else {
      root.pendingPassword = passwordText
      Greetd.createSession(user)
    }
  }

  function resetSessionIfAuthenticating() {
    if (!root.previewMode && Greetd.state === GreetdState.Authenticating) {
      Greetd.cancelSession()
      root.pendingPassword = ""
      root.promptText = "Password"
      root.echoResponse = false
    }
  }

  function runPowerAction(action) {
    root.confirmPowerAction = ""
    if (root.previewMode) {
      root.errorMessage = `Preview mode — skipped ${action}`
      return
    }
    if (action === "suspend") {
      Quickshell.execDetached(["systemctl", "suspend"])
    } else if (action === "restart") {
      Quickshell.execDetached(["systemctl", "reboot"])
    } else if (action === "shut down") {
      Quickshell.execDetached(["systemctl", "poweroff"])
    }
  }

  Connections {
    target: Greetd

    function onAuthMessage(message, error, responseRequired, echoResponse) {
      if (responseRequired) {
        if (root.pendingPassword !== "") {
          const pw = root.pendingPassword
          root.pendingPassword = ""
          Greetd.respond(pw)
        } else {
          root.busy = false
          root.promptText = message && message.length > 0 ? message : "Password"
          root.echoResponse = echoResponse
        }
      } else if (error) {
        root.errorMessage = message && message.length > 0 ? message : "Authentication error"
        Greetd.respond("")
      } else {
        Greetd.respond("")
      }
    }

    function onAuthFailure(message) {
      root.busy = false
      root.pendingPassword = ""
      root.promptText = "Password"
      root.echoResponse = false
      root.errorMessage = message && message.length > 0 ? message : "Incorrect password"
      root.shakeNonce += 1
    }

    function onReadyToLaunch() {
      root.busy = true
      const cmd = root.sessions[root.sessionIndex].command
      Greetd.launch(cmd, [], true)
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: win
      required property var modelData
      screen: modelData

      readonly property bool isPrimary: Quickshell.screens.length > 0 && screen === Quickshell.screens[0]

      anchors {
        top: true
        bottom: true
        left: true
        right: true
      }

      exclusiveZone: -1
      color: Theme.background
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: isPrimary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      WlrLayershell.namespace: "obsidian-greeter"

      // Pre-blurred OLED wallpaper backdrop
      Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("background.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        mipmap: true
      }

      // Subtle OLED diffusion veil
      Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.background, 0.28)
      }

      // Interactive greeter UI on the primary display
      Item {
        id: canvas
        anchors.fill: parent
        visible: win.isPrimary
        opacity: 0

        Component.onCompleted: {
          if (win.isPrimary) {
            introAnim.start()
            passwordField.forceActiveFocus()
          }
        }

        Shortcut {
          enabled: win.isPrimary && root.previewMode
          sequence: "Escape"
          onActivated: Qt.quit()
        }

        ParallelAnimation {
          id: introAnim
          NumberAnimation { target: canvas; property: "opacity"; from: 0; to: 1; duration: 360; easing.type: Easing.OutCubic }
          NumberAnimation { target: cardSlide; property: "y"; from: 12; to: 0; duration: 400; easing.type: Easing.OutCubic }
        }

        // Top Center Dynamic Island — matches Obsidian's Quickshell bar 1:1
        Rectangle {
          id: topIsland
          anchors {
            top: parent.top
            topMargin: 10
            horizontalCenter: parent.horizontalCenter
          }
          height: 36
          width: islandRow.implicitWidth + 26
          radius: 18
          color: Theme.glassHeavy
          border.width: 1
          border.color: Theme.glassBorder

          RowLayout {
            id: islandRow
            anchors.centerIn: parent
            spacing: 10

            // Accent dot
            Rectangle {
              Layout.preferredWidth: 9
              Layout.preferredHeight: 9
              radius: 5
              color: Theme.accent
              border.width: 1
              border.color: Theme.alpha(Theme.text, 0.25)
            }

            // Theme label
            Text {
              text: Theme.themeName
              color: Theme.subtext
              font.family: Theme.uiFont
              font.pixelSize: 11
              font.weight: Font.Medium
            }

            Rectangle {
              Layout.preferredWidth: 1
              Layout.preferredHeight: 14
              color: Theme.glassBorder
            }

            // Live date & clock
            Text {
              color: Theme.text
              font.family: Theme.uiFont
              font.weight: Font.Medium
              font.pixelSize: 12
              text: Qt.formatDateTime(clock.date, "ddd MMM d · h:mm")
            }

            Rectangle {
              Layout.preferredWidth: 1
              Layout.preferredHeight: 14
              color: Theme.glassBorder
            }

            // Battery readout
            Text {
              text: {
                const battery = UPower.displayDevice
                if (!battery.ready)
                  return "--%"
                const pct = battery.state === UPowerDeviceState.FullyCharged && battery.percentage >= 0.99
                  ? 100
                  : Math.round(battery.percentage * 100)
                return `${Math.max(0, Math.min(100, pct))}%`
              }
              color: Theme.subtext
              font.family: Theme.monoFont
              font.pixelSize: 11
            }

            Rectangle {
              Layout.preferredWidth: 1
              Layout.preferredHeight: 14
              color: Theme.glassBorder
            }

            // Inline session cycle pill
            Rectangle {
              id: sessionBtn
              Layout.preferredHeight: 26
              Layout.preferredWidth: sessionText.implicitWidth + 20
              radius: 13
              color: sessionMouse.containsMouse ? Theme.alpha(Theme.text, 0.08) : "transparent"
              Behavior on color { ColorAnimation { duration: 120 } }

              Text {
                id: sessionText
                anchors.centerIn: parent
                text: `${root.sessions[root.sessionIndex].name} ▾`
                color: sessionMouse.containsMouse ? Theme.bright : Theme.subtext
                font.family: Theme.uiFont
                font.pixelSize: 11
                Behavior on color { ColorAnimation { duration: 120 } }
              }

              MouseArea {
                id: sessionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: !root.busy
                onClicked: {
                  root.sessionIndex = (root.sessionIndex + 1) % root.sessions.length
                }
              }
            }

            Rectangle {
              Layout.preferredWidth: 1
              Layout.preferredHeight: 14
              color: Theme.glassBorder
            }

            // Power controls
            Repeater {
              model: [
                { label: "Sleep", action: "suspend", destructive: false },
                { label: "Restart", action: "restart", destructive: false },
                { label: "Power", action: "shut down", destructive: true }
              ]

              delegate: Rectangle {
                id: pBtn
                required property var modelData
                Layout.preferredHeight: 26
                Layout.preferredWidth: pLabel.implicitWidth + 18
                radius: 13
                color: pMouse.containsMouse
                  ? Theme.alpha(modelData.destructive ? Theme.red : Theme.text, 0.12)
                  : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                  id: pLabel
                  anchors.centerIn: parent
                  text: pBtn.modelData.label
                  color: pMouse.containsMouse
                    ? (pBtn.modelData.destructive ? Theme.red : Theme.bright)
                    : Theme.subtext
                  font.family: Theme.uiFont
                  font.pixelSize: 11
                  Behavior on color { ColorAnimation { duration: 120 } }
                }

                MouseArea {
                  id: pMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  enabled: !root.busy
                  onClicked: {
                    if (pBtn.modelData.action === "suspend") {
                      root.runPowerAction("suspend")
                    } else {
                      root.confirmPowerAction = pBtn.modelData.action
                    }
                  }
                }
              }
            }

            // Preview close button (only shown outside greetd)
            Rectangle {
              visible: root.previewMode
              Layout.preferredWidth: 1
              Layout.preferredHeight: 14
              color: Theme.glassBorder
            }

            Rectangle {
              visible: root.previewMode
              Layout.preferredHeight: 26
              Layout.preferredWidth: closeLabel.implicitWidth + 18
              radius: 13
              color: closeMouse.containsMouse ? Theme.alpha(Theme.accent, 0.24) : Theme.alpha(Theme.accent, 0.14)

              Text {
                id: closeLabel
                anchors.centerIn: parent
                text: "Close Preview"
                color: Theme.accent
                font.family: Theme.uiFont
                font.pixelSize: 11
                font.weight: Font.Medium
              }

              MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.quit()
              }
            }
          }
        }

        // Centered Frosted Obsidian Login Card
        Rectangle {
          id: loginCard
          anchors.centerIn: parent
          width: 356
          height: cardCol.implicitHeight + 44
          radius: 18
          color: Theme.glassHeavy
          border.width: 1
          border.color: Theme.glassBorder
          transform: Translate { id: cardSlide; y: 12 }

          ColumnLayout {
            id: cardCol
            anchors {
              left: parent.left
              right: parent.right
              top: parent.top
              margins: 22
            }
            spacing: 14

            // Header: large quiet time + date + editable username
            ColumnLayout {
              Layout.fillWidth: true
              spacing: 2

              Text {
                text: Qt.formatTime(clock.date, "HH:mm")
                color: Theme.bright
                font.family: Theme.uiFont
                font.weight: Font.Light
                font.pixelSize: 44
                font.letterSpacing: -1.5
              }

              Text {
                text: Qt.formatDateTime(clock.date, "dddd, MMMM d")
                color: Theme.subtext
                font.family: Theme.uiFont
                font.pixelSize: 12
                Layout.bottomMargin: 6
              }

              Controls.TextField {
                id: usernameField
                Layout.fillWidth: true
                implicitHeight: 28
                text: root.currentUser
                enabled: !root.busy
                color: Theme.text
                placeholderText: "username"
                placeholderTextColor: Theme.muted
                font.family: Theme.uiFont
                font.weight: Font.Medium
                font.pixelSize: 13
                leftPadding: 8
                rightPadding: 8
                selectByMouse: true
                selectionColor: Theme.accent
                selectedTextColor: Theme.background
                onTextChanged: root.resetSessionIfAuthenticating()
                onAccepted: passwordField.forceActiveFocus()
                background: Rectangle {
                  radius: 8
                  color: usernameField.activeFocus ? Theme.alpha(Theme.text, 0.06) : "transparent"
                  border.width: usernameField.activeFocus ? 1 : 0
                  border.color: Theme.glassBorder
                }
              }
            }

            // Rounded frosted password pill
            Item {
              Layout.fillWidth: true
              implicitHeight: 46

              transform: Translate { id: shakeTranslate; x: 0 }

              Connections {
                target: root
                function onShakeNonceChanged() {
                  passwordField.clear()
                  passwordField.forceActiveFocus()
                  shakeAnim.restart()
                }
              }

              SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: shakeTranslate; property: "x"; to: -7; duration: 48; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeTranslate; property: "x"; to: 7; duration: 56; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeTranslate; property: "x"; to: -4; duration: 48; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeTranslate; property: "x"; to: 4; duration: 48; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeTranslate; property: "x"; to: 0; duration: 44; easing.type: Easing.OutQuad }
              }

              Rectangle {
                anchors.fill: parent
                radius: 11
                color: Theme.alpha(Theme.background, 0.72)
                border.width: 1
                border.color: root.errorMessage !== ""
                  ? Theme.red
                  : passwordField.activeFocus
                    ? Theme.alpha(Theme.accent, 0.76)
                    : Theme.glassBorder
                Behavior on border.color { ColorAnimation { duration: 150 } }

                RowLayout {
                  anchors {
                    fill: parent
                    leftMargin: 14
                    rightMargin: 6
                  }
                  spacing: 6

                  Controls.TextField {
                    id: passwordField
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    placeholderText: root.promptText
                    placeholderTextColor: Theme.muted
                    color: Theme.bright
                    font.family: Theme.uiFont
                    font.pixelSize: 13
                    echoMode: root.echoResponse ? TextInput.Normal : TextInput.Password
                    passwordMaskDelay: 0
                    selectByMouse: true
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.background
                    enabled: !root.busy
                    onAccepted: root.submitAuth(usernameField.text, passwordField.text)
                    onTextChanged: {
                      if (text.length > 0 && root.errorMessage !== "")
                        root.errorMessage = ""
                    }
                    Keys.onEscapePressed: {
                      if (root.previewMode && text.length === 0)
                        Qt.quit()
                      else
                        clear()
                    }
                    background: Item {}
                  }

                  Rectangle {
                    id: submitBtn
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: 8
                    color: root.busy
                      ? Theme.muted
                      : submitMouse.containsMouse
                        ? Theme.accentHover
                        : Theme.accent
                    Behavior on color { ColorAnimation { duration: 130 } }

                    Text {
                      anchors.centerIn: parent
                      text: root.busy ? "…" : "→"
                      color: Theme.background
                      font.family: Theme.uiFont
                      font.weight: Font.DemiBold
                      font.pixelSize: 14
                    }

                    MouseArea {
                      id: submitMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      enabled: !root.busy
                      onClicked: root.submitAuth(usernameField.text, passwordField.text)
                    }
                  }
                }
              }
            }

            // Status / error line
            Text {
              Layout.fillWidth: true
              visible: root.errorMessage !== ""
              text: root.errorMessage
              color: root.previewMode ? Theme.subtext : Theme.red
              font.family: Theme.uiFont
              font.pixelSize: 11
              wrapMode: Text.WordWrap
            }
          }
        }

        // Power confirmation modal overlay
        Rectangle {
          anchors.fill: parent
          visible: root.confirmPowerAction !== ""
          color: Theme.alpha(Theme.background, 0.68)

          MouseArea {
            anchors.fill: parent
            onClicked: root.confirmPowerAction = ""
          }

          Rectangle {
            anchors.centerIn: parent
            width: 320
            height: confirmCol.implicitHeight + 44
            radius: 16
            color: Theme.glassHeavy
            border.width: 1
            border.color: Theme.glassBorder

            MouseArea {
              anchors.fill: parent
            }

            ColumnLayout {
              id: confirmCol
              anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 22
              }
              spacing: 18

              Text {
                text: `Ready to ${root.confirmPowerAction}?`
                color: Theme.bright
                font.family: Theme.uiFont
                font.weight: Font.Medium
                font.pixelSize: 15
              }

              RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item { Layout.fillWidth: true }

                Rectangle {
                  Layout.preferredHeight: 32
                  Layout.preferredWidth: cancelLbl.implicitWidth + 24
                  radius: 10
                  color: cancelMouse.containsMouse ? Theme.alpha(Theme.text, 0.10) : "transparent"

                  Text {
                    id: cancelLbl
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: Theme.subtext
                    font.family: Theme.uiFont
                    font.pixelSize: 12
                  }

                  MouseArea {
                    id: cancelMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.confirmPowerAction = ""
                  }
                }

                Rectangle {
                  Layout.preferredHeight: 32
                  Layout.preferredWidth: okLbl.implicitWidth + 28
                  radius: 10
                  color: root.confirmPowerAction === "restart" ? Theme.accent : Theme.red

                  Text {
                    id: okLbl
                    anchors.centerIn: parent
                    text: root.confirmPowerAction === "restart" ? "Restart" : "Shut down"
                    color: Theme.background
                    font.family: Theme.uiFont
                    font.weight: Font.DemiBold
                    font.pixelSize: 12
                  }

                  MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.runPowerAction(root.confirmPowerAction)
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
