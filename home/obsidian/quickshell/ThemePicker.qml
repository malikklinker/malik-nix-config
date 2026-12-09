pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

Rectangle {
  id: root
  implicitWidth: 24
  implicitHeight: 24
  radius: 12
  color: pointer.containsMouse || picker.visible ? Theme.alpha(Theme.text, 0.10) : "transparent"

  property var wallpapers: []
  property string statusMessage: ""
  property bool hasError: false

  readonly property var accents: [
    { name: "crimson", hex: "#ff2e63" },
    { name: "glacier", hex: "#38bdf8" },
    { name: "violet",  hex: "#a855f7" },
    { name: "emerald", hex: "#22c55e" },
    { name: "sakura",  hex: "#f472b6" },
    { name: "mono",    hex: "#f4f4f5" }
  ]

  function refreshWallpapers() {
    if (!listProc.running) listProc.running = true
  }

  function show() {
    statusMessage = ""
    hasError = false
    refreshWallpapers()
    picker.visible = true
  }

  function applyAccent(name) {
    if (applyProc.running) return
    hasError = false
    statusMessage = `Applying ${name}…`
    applyProc.command = ["obsidian-theme", name]
    applyProc.running = true
  }

  function applyWallpaper(path) {
    if (applyProc.running) return
    hasError = false
    const file = path.split("/").pop()
    statusMessage = `Applying ${file}…`
    applyProc.command = ["obsidian-theme", "image", path]
    applyProc.running = true
  }

  IpcHandler {
    target: "theme"
    function openPicker(): void { root.show() }
  }

  Rectangle {
    anchors.centerIn: parent
    width: 10
    height: 10
    radius: 5
    color: Theme.accent
    border.width: 2
    border.color: Theme.alpha(Theme.text, 0.22)
  }

  MouseArea {
    id: pointer
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: picker.visible ? picker.visible = false : root.show()
  }

  Process {
    id: listProc
    command: ["obsidian-theme", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        const lines = text.trim().split("\n").filter(l => l.length > 0)
        root.wallpapers = lines
      }
    }
  }

  Process {
    id: applyProc
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim() !== "") console.warn("obsidian-theme:", text.trim())
      }
    }
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0) {
        root.hasError = true
        root.statusMessage = "Failed to apply theme."
      } else {
        root.hasError = false
        root.statusMessage = ""
      }
    }
  }

  PopupWindow {
    id: picker
    anchor.item: root
    anchor.edges: Edges.Bottom | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    implicitWidth: 420
    implicitHeight: 452
    color: "transparent"
    grabFocus: true

    Rectangle {
      anchors.fill: parent
      radius: 16
      focus: true
      Keys.onEscapePressed: picker.visible = false
      color: Theme.glassHeavy
      border.width: 1
      border.color: Theme.glassBorder

      Text {
        x: 18
        y: 16
        text: "Appearance"
        color: Theme.text
        font.pixelSize: 14
        font.weight: Font.DemiBold
        font.family: Theme.uiFont
      }

      Text {
        anchors.right: parent.right
        anchors.rightMargin: 18
        y: 18
        text: "Obsidian OLED"
        color: Theme.subtext
        font.pixelSize: 11
        font.family: Theme.monoFont
      }

      // Instant frosted-glass accent pills
      Row {
        id: accentRow
        x: 18
        y: 46
        width: parent.width - 36
        spacing: 6
        Repeater {
          model: root.accents
          delegate: Rectangle {
            id: pill
            required property var modelData
            width: (accentRow.width - accentRow.spacing * (root.accents.length - 1)) / root.accents.length
            height: 44
            radius: 10
            color: pillMouse.containsMouse ? Theme.alpha(Theme.text, 0.10) : Theme.surfaceGlass
            border.width: 1
            border.color: pillMouse.containsMouse ? pill.modelData.hex : Theme.glassBorder

            Column {
              anchors.centerIn: parent
              spacing: 4
              Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 12
                height: 12
                radius: 6
                color: pill.modelData.hex
              }
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: pill.modelData.name
                color: Theme.subtext
                font.pixelSize: 10
                font.family: Theme.uiFont
              }
            }

            MouseArea {
              id: pillMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              enabled: !applyProc.running
              onClicked: root.applyAccent(pill.modelData.name)
            }
          }
        }
      }

      Text {
        x: 18
        y: 104
        text: "Wallpapers"
        color: Theme.subtext
        font.pixelSize: 11
        font.weight: Font.Medium
        font.family: Theme.uiFont
      }

      Text {
        anchors.right: parent.right
        anchors.rightMargin: 18
        y: 105
        text: "~/Pictures/Wallpapers/Obsidian"
        color: Theme.muted
        font.pixelSize: 10
        font.family: Theme.monoFont
      }

      GridView {
        id: wallGrid
        x: 18
        y: 126
        width: parent.width - 36
        height: 286
        cellWidth: width / 2
        cellHeight: 118
        clip: true
        model: root.wallpapers

        delegate: Item {
          id: tile
          required property string modelData
          width: wallGrid.cellWidth
          height: wallGrid.cellHeight

          Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: 10
            clip: true
            color: Theme.surface
            border.width: 1
            border.color: tileMouse.containsMouse ? Theme.accent : Theme.glassBorder

            Image {
              anchors.fill: parent
              source: `file://${tile.modelData}`
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              sourceSize.width: 360
              sourceSize.height: 225
            }

            Rectangle {
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.bottom: parent.bottom
              height: 24
              color: Theme.alpha(Theme.background, 0.72)

              Text {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: tile.modelData.split("/").pop().replace(/\.[^.]+$/, "")
                color: Theme.text
                font.pixelSize: 10
                font.family: Theme.uiFont
              }
            }

            MouseArea {
              id: tileMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              enabled: !applyProc.running
              onClicked: root.applyWallpaper(tile.modelData)
            }
          }
        }
      }

      Text {
        x: 18
        y: 420
        width: parent.width - 36
        elide: Text.ElideRight
        text: root.statusMessage || "Click any accent or wallpaper for live update"
        color: root.hasError ? Theme.red : Theme.subtext
        font.pixelSize: 11
        font.family: Theme.uiFont
      }
    }
  }
}
