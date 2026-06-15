pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
  id: root

  property color background: "#1e1e2e"
  property color foreground: "#cdd6f4"

  function fg(a) { return Qt.rgba(foreground.r, foreground.g, foreground.b, a) }
  function bg(a) { return Qt.rgba(background.r, background.g, background.b, a) }

  readonly property color wsPill:        fg(0.4)
  readonly property color wsPillHover:   fg(0.5)
  readonly property color wsPillActive:  fg(0.6)
  readonly property color wsPillFg:      background
  readonly property color groupHover:    fg(0.10)
  readonly property color tooltipBg:     bg(0.95)
  readonly property color tooltipBorder: fg(0.10)
  readonly property color recordingRed:  "#a55555"

  readonly property string fontFamily: "Adwaita Sans"
  readonly property int    fontSize:   12
  readonly property int    fontWeight: Font.Medium

  function applyColors(colors) {
    if (colors.background) root.background = colors.background
    if (colors.foreground) root.foreground = colors.foreground
  }

  function applyPayload(payload) {
    try {
      var data = JSON.parse(payload)
      root.applyColors(data.colors || {})
    } catch (error) {
      console.warn("bar theme payload parse failed:", error)
    }
  }

  property var _themeIpc: IpcHandler {
    target: "omarchyTheme"

    function apply(payload: string): void {
      root.applyPayload(payload)
    }
  }
}
