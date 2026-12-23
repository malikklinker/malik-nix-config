pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Rectangle {
  id: root
  implicitWidth: 24
  implicitHeight: 24
  radius: 12
  color: pointer.containsMouse || drawer.visible ? Theme.alpha(Theme.text, 0.10) : "transparent"

  property string mediaStatus: ""
  property string mediaTitle: ""
  property string mediaArtist: ""
  property string mediaPlayer: ""
  property int nightLightTemp: 0 // 0 = off, else Kelvin (4200 / 3400 / 2700)
  property bool caffeineActive: false
  property string statusMessage: ""

  readonly property bool isPlaying: mediaStatus === "Playing"
  readonly property bool hasMedia: mediaTitle !== ""

  function refreshMedia() {
    if (!mediaQuery.running) mediaQuery.running = true
  }

  function refreshNightLight() {
    if (!nightCheckProc.running) nightCheckProc.running = true
  }

  function show() {
    statusMessage = ""
    refreshMedia()
    refreshNightLight()
    drawer.visible = true
  }

  function mediaAction(cmd) {
    Quickshell.execDetached(["playerctl", "--player=YoutubeMusic,%any", cmd])
    mediaRefreshDelay.restart()
  }

  function setNightLight(temp) {
    nightLightTemp = temp
    if (temp === 0) {
      Quickshell.execDetached(["sh", "-c", "pkill -x hyprsunset >/dev/null 2>&1 || true"])
      statusMessage = "Night Light off"
    } else {
      Quickshell.execDetached([
        "sh", "-c",
        `pkill -x hyprsunset >/dev/null 2>&1 || true; exec hyprsunset -t ${temp}`
      ])
      statusMessage = `Night Light ${temp}K`
    }
  }

  function toggleCaffeine() {
    caffeineActive = !caffeineActive
    if (caffeineActive) {
      caffeineProc.running = true
      statusMessage = "Caffeine enabled (idle & sleep inhibited)"
    } else {
      caffeineProc.running = false
      statusMessage = "Caffeine disabled"
    }
  }

  Component.onCompleted: {
    refreshMedia()
    refreshNightLight()
  }

  IpcHandler {
    target: "ambient"
    function open(): void { root.show() }
    function toggle(): void { drawer.visible ? drawer.visible = false : root.show() }
  }

  // Signature left accent dot on the Dynamic Island.
  Rectangle {
    id: indicatorDot
    anchors.centerIn: parent
    width: 10
    height: 10
    radius: 5
    color: root.caffeineActive ? Theme.yellow : Theme.accent
    border.width: root.nightLightTemp > 0 ? 2 : 1
    border.color: root.nightLightTemp > 0
      ? Theme.alpha(Theme.yellow, 0.85)
      : Theme.alpha(Theme.text, 0.25)

    SequentialAnimation on opacity {
      running: root.isPlaying
      loops: Animation.Infinite
      NumberAnimation { from: 1.0; to: 0.45; duration: 900; easing.type: Easing.InOutSine }
      NumberAnimation { from: 0.45; to: 1.0; duration: 900; easing.type: Easing.InOutSine }
      onRunningChanged: if (!running) indicatorDot.opacity = 1.0
    }
  }

  MouseArea {
    id: pointer
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor
    onClicked: mouse => {
      if (mouse.button === Qt.RightButton) {
        root.mediaAction("play-pause")
      } else {
        drawer.visible ? drawer.visible = false : root.show()
      }
    }
  }

  Timer {
    interval: 3000
    running: true
    repeat: true
    onTriggered: root.refreshMedia()
  }

  Timer {
    id: mediaRefreshDelay
    interval: 220
    onTriggered: root.refreshMedia()
  }

  Process {
    id: mediaQuery
    command: [
      "playerctl",
      "--player=YoutubeMusic,%any",
      "metadata",
      "--format",
      "{{status}}\t{{title}}\t{{artist}}\t{{playerName}}"
    ]
    stdout: StdioCollector {
      onStreamFinished: {
        const line = text.trim()
        if (!line) {
          root.mediaStatus = ""
          root.mediaTitle = ""
          root.mediaArtist = ""
          root.mediaPlayer = ""
          return
        }
        const parts = line.split("\t")
        root.mediaStatus = parts[0] || ""
        root.mediaTitle = parts[1] || ""
        root.mediaArtist = parts[2] || ""
        root.mediaPlayer = parts[3] || ""
      }
    }
    onExited: (code, status) => {
      if (code !== 0) {
        root.mediaStatus = ""
        root.mediaTitle = ""
        root.mediaArtist = ""
        root.mediaPlayer = ""
      }
    }
  }

  Process {
    id: nightCheckProc
    command: ["sh", "-c", "pgrep -x hyprsunset >/dev/null && echo on || echo off"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.trim() === "off") root.nightLightTemp = 0
        else if (root.nightLightTemp === 0) root.nightLightTemp = 3400
      }
    }
  }

  Process {
    id: caffeineProc
    command: [
      "systemd-inhibit",
      "--what=idle:sleep",
      "--who=Obsidian",
      "--why=Caffeine mode",
      "sleep",
      "infinity"
    ]
    onExited: root.caffeineActive = false
  }

  PopupWindow {
    id: drawer
    anchor.item: root
    anchor.edges: Edges.Bottom | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    implicitWidth: 392
    implicitHeight: contentCol.implicitHeight + 32
    color: "transparent"
    grabFocus: true

    Rectangle {
      anchors.fill: parent
      radius: 16
      focus: true
      Keys.onEscapePressed: drawer.visible = false
      color: Theme.glassHeavy
      border.width: 1
      border.color: Theme.glassBorder

      ColumnLayout {
        id: contentCol
        anchors {
          left: parent.left
          right: parent.right
          top: parent.top
          margins: 16
        }
        spacing: 12

        // Header
        RowLayout {
          Layout.fillWidth: true
          Text {
            text: "Ambient"
            color: Theme.text
            font.pixelSize: 14
            font.weight: Font.DemiBold
            font.family: Theme.uiFont
          }
          Item { Layout.fillWidth: true }
          Text {
            text: Theme.themeName
            color: Theme.subtext
            font.pixelSize: 11
            font.family: Theme.monoFont
          }
        }

        // Now Playing (MPRIS / Pear)
        Rectangle {
          Layout.fillWidth: true
          implicitHeight: 68
          radius: 12
          color: Theme.surfaceGlass
          border.width: 1
          border.color: root.isPlaying ? Theme.alpha(Theme.accent, 0.45) : Theme.glassBorder

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            spacing: 10

            ColumnLayout {
              Layout.fillWidth: true
              spacing: 2

              Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.hasMedia ? root.mediaTitle : "Nothing playing"
                color: root.hasMedia ? Theme.text : Theme.muted
                font.pixelSize: 12
                font.weight: Font.Medium
                font.family: Theme.uiFont
              }
              Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.hasMedia
                  ? (root.mediaArtist || root.mediaPlayer || "Media")
                  : "Start Pear or any MPRIS player"
                color: Theme.subtext
                font.pixelSize: 11
                font.family: Theme.uiFont
              }
            }

            Row {
              spacing: 4
              Repeater {
                model: [
                  { glyph: "󰒮", cmd: "previous", primary: false },
                  { glyph: root.isPlaying ? "󰏤" : "󰐊", cmd: "play-pause", primary: true },
                  { glyph: "󰒭", cmd: "next", primary: false }
                ]
                delegate: Rectangle {
                  id: mediaBtn
                  required property var modelData
                  width: 30
                  height: 30
                  radius: 15
                  color: mediaBtn.modelData.primary
                    ? (mBtnArea.containsMouse ? Theme.accent : Theme.alpha(Theme.accent, 0.85))
                    : (mBtnArea.containsMouse ? Theme.alpha(Theme.text, 0.12) : "transparent")

                  Text {
                    anchors.centerIn: parent
                    text: mediaBtn.modelData.glyph
                    color: mediaBtn.modelData.primary ? Theme.background : Theme.text
                    font.pixelSize: 14
                    font.family: Theme.monoFont
                  }

                  MouseArea {
                    id: mBtnArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.mediaAction(mediaBtn.modelData.cmd)
                  }
                }
              }
            }
          }
        }

        // Ambient Toggles: Night Light + Caffeine
        RowLayout {
          Layout.fillWidth: true
          spacing: 8

          // Night Light chips
          Rectangle {
            Layout.fillWidth: true
            implicitHeight: 40
            radius: 10
            color: Theme.surfaceGlass
            border.width: 1
            border.color: root.nightLightTemp > 0 ? Theme.alpha(Theme.accent, 0.45) : Theme.glassBorder

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: 10
              anchors.rightMargin: 6
              spacing: 4

              Text {
                text: "󰖔"
                color: root.nightLightTemp > 0 ? Theme.accent : Theme.subtext
                font.pixelSize: 13
                font.family: Theme.monoFont
              }

              Item { Layout.fillWidth: true }

              Repeater {
                model: [
                  { label: "Off", temp: 0 },
                  { label: "4200", temp: 4200 },
                  { label: "3400", temp: 3400 },
                  { label: "2700", temp: 2700 }
                ]
                delegate: Rectangle {
                  id: nlChip
                  required property var modelData
                  readonly property bool active: root.nightLightTemp === nlChip.modelData.temp
                  implicitWidth: nlText.implicitWidth + 12
                  height: 26
                  radius: 7
                  color: nlChip.active
                    ? Theme.accent
                    : (nlMouse.containsMouse ? Theme.alpha(Theme.text, 0.10) : "transparent")

                  Text {
                    id: nlText
                    anchors.centerIn: parent
                    text: nlChip.modelData.label
                    color: nlChip.active ? Theme.background : Theme.subtext
                    font.pixelSize: 10
                    font.weight: nlChip.active ? Font.DemiBold : Font.Normal
                    font.family: Theme.monoFont
                  }

                  MouseArea {
                    id: nlMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.setNightLight(nlChip.modelData.temp)
                  }
                }
              }
            }
          }

          // Caffeine toggle
          Rectangle {
            implicitWidth: 104
            implicitHeight: 40
            radius: 10
            color: root.caffeineActive
              ? Theme.alpha(Theme.accent, 0.22)
              : (cafMouse.containsMouse ? Theme.alpha(Theme.text, 0.10) : Theme.surfaceGlass)
            border.width: 1
            border.color: root.caffeineActive ? Theme.accent : Theme.glassBorder

            Row {
              anchors.centerIn: parent
              spacing: 6
              Text {
                text: "󰅶"
                color: root.caffeineActive ? Theme.accent : Theme.subtext
                font.pixelSize: 13
                font.family: Theme.monoFont
              }
              Text {
                text: "Caffeine"
                color: root.caffeineActive ? Theme.text : Theme.subtext
                font.pixelSize: 11
                font.weight: root.caffeineActive ? Font.Medium : Font.Normal
                font.family: Theme.uiFont
              }
            }

            MouseArea {
              id: cafMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.toggleCaffeine()
            }
          }
        }

        // Footer hint
        Text {
          Layout.fillWidth: true
          elide: Text.ElideRight
          text: root.statusMessage || "Switch OS theme: obsidian-theme <crimson|glacier|violet|emerald|sakura|mono>"
          color: Theme.muted
          font.pixelSize: 10
          font.family: Theme.monoFont
        }
      }
    }
  }
}
