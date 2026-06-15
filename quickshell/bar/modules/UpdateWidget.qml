import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Replicates custom/update – shows "" when update available, hidden otherwise
// font-size 10px; margin-left 5px
Item {
  id: root
  implicitWidth:  visible ? Math.max(12, lbl.implicitWidth) + 5 : 0
  implicitHeight: 28

  property bool updateAvailable: false
  visible: updateAvailable

  Process {
    id: updateProc
    command: ["bash","-c","omarchy-update-available >/dev/null 2>&1; echo $?"]
    running: false
    stdout: SplitParser {
      onRead: function(line) {
        // script exits 0 when update available
        updateProc.exitCode = line.trim()
      }
    }
    onExited: {
      root.updateAvailable = updateProc.exitCode === "0"
    }
    property string exitCode: "1"
  }

  Timer {
    interval: 21600000   // 6 hours
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { updateProc.exitCode = "1"; updateProc.running = true }
  }

  Text {
    id: lbl
    anchors.centerIn: parent
    text: "sync"
    color: Theme.foreground
    font.family: "Material Symbols Rounded"
    font.pixelSize: 11
  }

  HoverHandler { id: hov }

  CommandRunner {
    id: runner
  }

  TapHandler {
    onTapped: runner.run("omarchy-launch-floating-terminal-with-presentation omarchy-update")
  }

  BarTooltip {
    target: root
    hovered: hov.hovered
    tooltipText: "Omarchy update available"
  }
}
