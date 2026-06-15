import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Replicates custom/notification-silencing-indicator
Item {
  id: root
  implicitWidth:  visible ? Math.max(12, lbl.implicitWidth) + 5 : 0
  implicitHeight: 28

  property string iconText: ""
  property bool   active:   false

  visible: iconText !== ""

  Process {
    id: notifProc
    command: ["bash","-c",
      "$OMARCHY_PATH/default/waybar/indicators/notification-silencing.sh 2>/dev/null || echo '{\"text\":\"\",\"class\":\"\"}'"]
    running: false
    stdout: SplitParser {
      onRead: function(line) { notifProc.out += line }
    }
    onExited: {
      try {
        var obj = JSON.parse(notifProc.out.trim())
        root.iconText = obj.text || ""
        root.active   = (obj.class === "active")
      } catch(e) {}
      notifProc.out = ""
    }
    property string out: ""
  }

  Timer {
    interval: 500; running: true; repeat: true; triggeredOnStart: true
    onTriggered: { notifProc.out = ""; notifProc.running = true }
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
    onTapped: runner.run("omarchy-toggle-notification-silencing")
  }
}
