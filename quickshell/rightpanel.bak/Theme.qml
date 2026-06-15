pragma Singleton
import QtQuick
import Quickshell.Io
import Qt.labs.platform

QtObject {
  id: root

  property color background: "#1e1e2e"
  property color foreground: "#cdd6f4"

  function fg(a) { return Qt.rgba(foreground.r, foreground.g, foreground.b, a) }
  function bg(a) { return Qt.rgba(background.r, background.g, background.b, a) }

  readonly property color groupHover:    fg(0.10)
  readonly property color tooltipBg:     bg(0.95)
  readonly property color tooltipBorder: fg(0.10)

  readonly property string fontFamily: "Adwaita Sans"
  readonly property int    fontSize:   12
  readonly property int    fontWeight: Font.Medium

  property var _proc: Process {
    id: catProc
    command: ["bash", "-c", "cat ~/.config/omarchy/current/theme/waybar.css"]
    stdout: SplitParser {
      onRead: function(line) { catProc.buf += line + "\n" }
    }
    onExited: {
      var re = /@define-color\s+(\w+)\s+(#[0-9a-fA-F]{3,8})\s*;/g
      var m
      while ((m = re.exec(catProc.buf)) !== null) {
        if (m[1] === "background") root.background = m[2]
        if (m[1] === "foreground") root.foreground = m[2]
      }
      catProc.buf = ""
    }
    property string buf: ""
  }

  property var _timer: Timer {
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { catProc.buf = ""; catProc.running = true }
  }
}