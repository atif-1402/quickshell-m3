import QtQuick
import ".."
import Quickshell
import Quickshell.Io

Item {
  id: root
  implicitWidth:  visible ? Math.max(12, lbl.implicitWidth) + 5 : 0
  implicitHeight: 28

  property bool active: false
  property bool wasActive: false
  visible: active

  Process {
    id: recProc
    command: ["bash","-c","pgrep -f '^gpu-screen-recorder' >/dev/null 2>&1; echo $?"]
    running: false
    stdout: SplitParser {
      onRead: function(line) {
        recProc.exitCode = line.trim()
      }
    }
    onExited: {
      var nowActive = recProc.exitCode === "0"
      if (root.wasActive && !nowActive) {
        root.sendStopNotification()
      }
      root.wasActive = nowActive
      root.active = nowActive
    }
    property string exitCode: "1"
  }

  Timer {
    interval: 500; running: true; repeat: true; triggeredOnStart: true
    onTriggered: recProc.running = true
  }

  CommandRunner {
    id: runner
  }

  function sendStopNotification() {
    notifyProc.running = true
  }

  Process {
    id: notifyProc
    command: ["bash","-c","f=$(cat /tmp/omarchy-screenrecord-filename 2>/dev/null); p=\"${f%.mp4}-preview.png\"; ffmpeg -y -i \"$f\" -ss 00:00:00.1 -vframes 1 -q:v 2 \"$p\" -loglevel quiet 2>/dev/null; notify-send 'Screen recording saved' 'Open with Super + Alt + , (or click this)' -t 10000 -i \"${p:-$f}\" -A 'default=open' 2>/dev/null; rm -f \"$p\""]
    running: false
  }

  Text {
    id: lbl
    anchors.centerIn: parent
    text: "screen_record"
    color: Theme.recordingRed
    font.family: "Material Symbols Rounded"
    font.pixelSize: 11
    opacity: 1

    SequentialAnimation on opacity {
      loops: Animation.Infinite
      running: root.active
      PauseAnimation { duration: 400 }
      NumberAnimation { to: 0.3; duration: 400; easing.type: Easing.InOutSine }
      NumberAnimation { to: 1; duration: 400; easing.type: Easing.InOutSine }
    }
  }

  TapHandler {
    onTapped: runner.run("omarchy-capture-screenrecording")
  }
}
