import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Replicates custom/idle-indicator
// .active → color: @foreground (full opacity)
Item {
  id: root
  implicitWidth:  visible ? Math.max(12, lbl.implicitWidth) + 5 : 0
  implicitHeight: 28

  property string iconText: ""
  property bool   active:   false

  visible: iconText !== ""

  Process {
    id: idleProc
    command: ["bash","-c",
      "$OMARCHY_PATH/default/waybar/indicators/idle.sh 2>/dev/null || echo '{\"text\":\"\",\"class\":\"\"}'"]
    running: false
    stdout: SplitParser {
      onRead: function(line) { idleProc.out += line }
    }
    onExited: {
      try {
        var obj = JSON.parse(idleProc.out.trim())
        root.iconText = obj.text || ""
        root.active   = (obj.class === "active")
      } catch(e) {}
      idleProc.out = ""
    }
    property string out: ""
  }

  Timer {
    interval: 500; running: true; repeat: true; triggeredOnStart: true
    onTriggered: { idleProc.out = ""; idleProc.running = true }
  }

  CommandRunner {
    id: runner
  }

  Text {
    id: lbl
    anchors.centerIn: parent
    text: root.iconText
    color: root.active ? Theme.foreground : Qt.rgba(Theme.foreground.r, Theme.foreground.g, Theme.foreground.b, 0.5)
    font.family: "Material Symbols Rounded"
    font.pixelSize: 11
  }

  TapHandler {
    onTapped: runner.run("omarchy-toggle-idle")
  }
}
