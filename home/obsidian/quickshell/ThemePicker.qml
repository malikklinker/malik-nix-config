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
  property string errorMessage: ""

  function show() {
    search.text = ""
    errorMessage = ""
    picker.visible = true
    search.forceActiveFocus()
  }

  function choose(theme) {
    if (applyTheme.running) return
    errorMessage = ""
    applyTheme.command = [`${Theme.configHome}/desktop-theme/apply`, theme.slug]
    applyTheme.running = true
  }

  IpcHandler {
    target: "theme"
    function openPicker(): void { root.show() }
  }

  // Minimal accent dot instead of a floral glyph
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
    id: applyTheme
    stderr: StdioCollector {
      onStreamFinished: {
        if (text.trim() !== "") console.warn("Theme switcher:", text.trim())
      }
    }
    onExited: (exitCode, exitStatus) => {
      if (exitCode !== 0)
        root.errorMessage = "Could not apply palette. Try theme-set in a terminal."
    }
  }

  PopupWindow {
    id: picker
    anchor.item: root
    anchor.edges: Edges.Bottom | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    implicitWidth: 376
    implicitHeight: 496
    color: "transparent"
    grabFocus: true

    Rectangle {
      anchors.fill: parent
      radius: 16
      color: Theme.glassHeavy
      border.width: 1
      border.color: Theme.glassBorder

      Text {
        x: 18
        y: 16
        text: "Palette"
        color: Theme.text
        font.pixelSize: 14
        font.weight: Font.DemiBold
        font.family: Theme.uiFont
      }

      // Quick OLED accent pills
      Row {
        id: obsidianRow
        x: 18
        y: 44
        width: parent.width - 36
        spacing: 8
        Repeater {
          model: Theme.catalog.filter(theme => theme.slug.startsWith("obsidian-"))
          delegate: Rectangle {
            id: pill
            required property var modelData
            property bool active: modelData.slug === Theme.current.slug
            width: (obsidianRow.width - obsidianRow.spacing * 4) / 5
            height: 44
            radius: 10
            color: pill.active ? Theme.alpha(Theme.accent, 0.16) : Theme.surfaceGlass
            border.width: 1
            border.color: pill.active ? Theme.accent : pillMouse.containsMouse ? Theme.alpha(Theme.text, 0.25) : Theme.glassBorder

            Column {
              anchors.centerIn: parent
              spacing: 4
              Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 12
                height: 12
                radius: 6
                color: pill.modelData.colors.accent
              }
              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: pill.modelData.slug.replace("obsidian-", "")
                color: pill.active ? Theme.text : Theme.subtext
                font.pixelSize: 10
                font.family: Theme.uiFont
              }
            }

            MouseArea {
              id: pillMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              enabled: !applyTheme.running
              onClicked: root.choose(pill.modelData)
            }
          }
        }
      }

      Rectangle {
        x: 18
        y: 100
        width: parent.width - 36
        height: 36
        color: Theme.surfaceGlass
        border.width: 1
        border.color: search.activeFocus ? Theme.accent : Theme.glassBorder
        radius: 10

        TextInput {
          id: search
          anchors.fill: parent
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          verticalAlignment: TextInput.AlignVCenter
          color: Theme.text
          selectionColor: Theme.overlay
          font.pixelSize: 12
          font.family: Theme.uiFont
          clip: true
          Keys.onEscapePressed: picker.visible = false
          Keys.onDownPressed: schemes.forceActiveFocus()
          Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: search.text === ""
            text: "Search all palettes…"
            color: Theme.subtext
            font: search.font
          }
        }
      }

      ListView {
        id: schemes
        x: 12
        y: 146
        width: parent.width - 24
        height: 300
        clip: true
        spacing: 3
        keyNavigationEnabled: true
        model: Theme.catalog.filter(theme => {
          const query = search.text.trim().toLowerCase()
          if (query === "") return !theme.slug.startsWith("obsidian-")
          return `${theme.name} ${theme.slug}`.toLowerCase().includes(query)
        })
        Keys.onEscapePressed: picker.visible = false
        Keys.onReturnPressed: {
          if (currentIndex >= 0) root.choose(model[currentIndex])
        }

        delegate: Rectangle {
          id: row
          required property var modelData
          required property int index
          width: schemes.width
          height: 46
          radius: 10
          color: row.modelData.slug === Theme.current.slug ? Theme.surfaceGlass
            : choice.containsMouse || ListView.isCurrentItem && schemes.activeFocus ? Theme.alpha(Theme.text, 0.08) : "transparent"

          Text {
            x: 12
            y: 6
            width: parent.width - 42
            elide: Text.ElideRight
            text: row.modelData.name
            color: Theme.text
            font.pixelSize: 12
            font.family: Theme.uiFont
          }
          Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 6
            text: row.modelData.slug === Theme.current.slug ? "✓" : ""
            color: Theme.accent
            font.pixelSize: 12
          }
          Row {
            x: 12
            y: 26
            spacing: 4
            Repeater {
              model: row.modelData.swatches
              delegate: Rectangle {
                required property string modelData
                width: 24
                height: 10
                radius: 3
                color: modelData
              }
            }
          }
          MouseArea {
            id: choice
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !applyTheme.running
            onClicked: root.choose(row.modelData)
          }
        }
      }

      Text {
        x: 18
        y: 458
        width: parent.width - 36
        height: 26
        elide: Text.ElideRight
        text: root.errorMessage || (applyTheme.running ? "Applying…" : Theme.current.name)
        color: root.errorMessage !== "" ? Theme.red : Theme.subtext
        font.pixelSize: 11
        font.family: Theme.uiFont
      }
    }
  }
}
