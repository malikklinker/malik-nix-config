pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`
  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || `${Quickshell.env("HOME")}/.local/state`
  readonly property string uiFont: "Inter"
  readonly property string monoFont: "GeistMono Nerd Font"

  property var catalog: []
  property var current: ({
    slug: "obsidian-crimson", name: "Obsidian Crimson", variant: "dark",
    colors: {
      background: "#020204", surface: "#0a0a0e", overlay: "#181820", muted: "#525263",
      subtext: "#8e8ea0", text: "#e2e4ea", accent: "#f43f5e", secondary: "#94a3b8",
      red: "#f43f5e", yellow: "#c4b5fd"
    }
  })

  function alpha(c, a) {
    return Qt.rgba(c.r, c.g, c.b, a)
  }

  readonly property color background: current.colors.background
  readonly property color surface: current.colors.surface
  readonly property color overlay: current.colors.overlay
  readonly property color muted: current.colors.muted
  readonly property color subtext: current.colors.subtext
  readonly property color text: current.colors.text
  readonly property color accent: current.colors.accent
  readonly property color red: current.colors.red
  readonly property color yellow: current.colors.yellow

  readonly property color glass: alpha(background, 0.78)
  readonly property color glassHeavy: alpha(background, 0.88)
  readonly property color surfaceGlass: alpha(surface, 0.82)
  readonly property color glassBorder: alpha(text, 0.12)

  FileView {
    path: `${root.configHome}/desktop-theme/catalog.json`
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try { root.catalog = JSON.parse(text()) }
      catch (error) { console.warn("Could not read theme catalog:", error) }
    }
  }

  FileView {
    path: `${root.stateHome}/obsidian-theme/theme.json`
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        const theme = JSON.parse(text())
        if (theme.colors && theme.slug) root.current = theme
      } catch (error) { console.warn("Could not read Matugen palette:", error) }
    }
  }
}
