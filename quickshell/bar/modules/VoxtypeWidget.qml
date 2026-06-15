import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Replicates custom/voxtype
// States: idle → "", recording → "󰍬" (red), transcribing → "󰔟"
Item {
  id: root
  implicitWidth:  visible ? Math.max(12, lbl.implicitWidth) + 5 : 0
  implicitHeight: 28

  property string state:    "idle"   // idle / recording / transcribing
  property string tooltip:  ""

  readonly property string displayIcon: {
    if (state === "recording")    return "mic"
    if (state === "transcribing") return "auto_awesome"
    return ""
  }

  visible: displayIcon !== ""

  Process {
    id: vtProc
    command: ["bash","-c",
      "if command -v voxtype >/dev/null 2>&1; then " +
      "timeout 1 voxtype status --extended --format json 2>/dev/null | jq -c '. + {alt: .class}' 2>/dev/null; " +
      "else echo '{\"text\":\"idle\",\"tooltip\":\"\"}'; fi"]
    running: false
    stdout: SplitParser {
      onRead: function(line) { vtProc.out += line }
    }
    onExited: {
      try {
        var obj = JSON.parse(vtProc.out.trim())
        root.state   = obj.text || obj.alt || obj.class || "idle"
        root.tooltip = obj.tooltip || ""
      } catch(e) { root.state = "idle" }
      vtProc.out = ""
    }
    property string out: ""
  }

  Timer {
    interval: 300; running: true; repeat: true; triggeredOnStart: true
    onTriggered: { vtProc.out = ""; vtProc.running = true }
  }

  Text {
    id: lbl
    anchors.centerIn: parent
    text: root.displayIcon
    color: root.state === "recording" ? Theme.recordingRed : Theme.foreground
    font.family: "Material Symbols Rounded"
    font.pixelSize: 11
  }

  HoverHandler { id: hov }

  CommandRunner {
    id: runner
  }

  TapHandler {
    acceptedButtons: Qt.LeftButton
    onTapped: runner.run("omarchy-voxtype-model")
  }
  TapHandler {
    acceptedButtons: Qt.RightButton
    onTapped: runner.run("omarchy-voxtype-config")
  }

  BarTooltip {
    target: root
    hovered: hov.hovered
    tooltipText: root.tooltip
  }
}
