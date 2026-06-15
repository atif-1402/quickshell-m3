pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
  id: root

  property color background: "#1e1e2e"
  property color foreground: "#cdd6f4"

  function fg(a) { return Qt.rgba(foreground.r, foreground.g, foreground.b, a) }
  function bg(a) { return Qt.rgba(background.r, background.g, background.b, a) }

  function applyColors(colors) {
    if (colors.background) root.background = colors.background
    if (colors.foreground) root.foreground = colors.foreground
  }

  function applyPayload(payload) {
    try {
      var data = JSON.parse(payload)
      root.applyColors(data.colors || {})
    } catch (error) {
      console.warn("clock theme payload parse failed:", error)
    }
  }

  property var _themeIpc: IpcHandler {
    target: "omarchyTheme"

    function apply(payload: string): void {
      root.applyPayload(payload)
    }
  }
}
