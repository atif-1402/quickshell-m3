import QtQuick
import Quickshell.Io
import ".."

Item {
  id: root
  implicitWidth: shell.width
  implicitHeight: 28

  property int    capacity: 100
  property bool   charging: false
  property string hostname: ""
  property string tooltipText: capacity + "%" + (charging ? " · Charging" : " · " + hostname)

  property color fillColor: {
    if (capacity <= 10) return "#f38ba8"
    if (capacity <= 20) return "#fab387"
    if (charging)       return "#a6e3a1"
    return Theme.fg(0.6)
  }

  property string pillText: charging ? "electric_bolt" : (hostname !== "" ? hostname : capacity + "%")

  Process {
    id: battProc
    command: ["bash", "-c", "cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1; cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1"]
    stdout: SplitParser {
      onRead: function(line) { battProc.lines.push(line.trim()) }
    }
    onExited: {
      if (battProc.lines.length >= 1) root.capacity = parseInt(battProc.lines[0]) || 100
      if (battProc.lines.length >= 2) root.charging  = (battProc.lines[1] === "Charging")
      battProc.lines = []
    }
    property var lines: []
  }

  Process {
    id: hostProc
    command: ["hostname"]
    stdout: SplitParser {
      onRead: function(line) { root.hostname = line.trim() }
    }
    Component.onCompleted: running = true
  }

  Timer {
    interval: 300
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { battProc.lines = []; battProc.running = true }
  }

  // ── pill ─────────────────────────────────────────────────
  Rectangle {
    id: shell
    anchors.centerIn: parent
    width: Math.max(36, labelText.implicitWidth + 16)
    height: 18
    radius: height / 2
    color: Theme.fg(0.15)
    clip: true

    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    transform: Scale {
      id: pillScale
      origin.x: shell.width / 2
      origin.y: shell.height / 2
      xScale: 1
      yScale: 1
      Behavior on xScale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
      Behavior on yScale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    }

    // fill
    Rectangle {
      anchors {
        left: parent.left
        top: parent.top
        bottom: parent.bottom
      }
      width: Math.max(shell.radius * 2, shell.width * root.capacity / 100)
      radius: shell.radius
      color: root.fillColor

      Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
      Behavior on color { ColorAnimation  { duration: 300 } }
    }

    // ripple
    Rectangle {
      id: ripple
      anchors.centerIn: parent
      width: 0
      height: width
      radius: width / 2
      color: Theme.fg(0.2)
      opacity: 0
      visible: width > 0
    }

    // label
    Text {
      id: labelText
      anchors.centerIn: parent
      text: root.pillText
      font.family: root.charging ? "Material Symbols Rounded" : Theme.fontFamily
      font.pixelSize: 9
      font.weight: Font.Medium
      color: Theme.background
    }
  }

  SequentialAnimation {
    id: clickAnim

    // squeeze in
    ParallelAnimation {
      NumberAnimation { target: pillScale; property: "xScale"; to: 0.88; duration: 80; easing.type: Easing.OutCubic }
      NumberAnimation { target: pillScale; property: "yScale"; to: 0.88; duration: 80; easing.type: Easing.OutCubic }
    }
    // bounce back with overshoot
    ParallelAnimation {
      NumberAnimation { target: pillScale; property: "xScale"; to: 1.08; duration: 120; easing.type: Easing.OutCubic }
      NumberAnimation { target: pillScale; property: "yScale"; to: 1.08; duration: 120; easing.type: Easing.OutCubic }
    }
    ParallelAnimation {
      NumberAnimation { target: pillScale; property: "xScale"; to: 1.0; duration: 100; easing.type: Easing.OutCubic }
      NumberAnimation { target: pillScale; property: "yScale"; to: 1.0; duration: 100; easing.type: Easing.OutCubic }
    }
  }

  SequentialAnimation {
    id: rippleAnim
    ParallelAnimation {
      NumberAnimation { target: ripple; property: "width"; from: 0; to: shell.width * 2; duration: 350; easing.type: Easing.OutCubic }
      NumberAnimation { target: ripple; property: "opacity"; from: 0.5; to: 0; duration: 350; easing.type: Easing.OutCubic }
    }
    ScriptAction { script: ripple.width = 0 }
  }

  HoverHandler { id: hov }

  TapHandler {
    onTapped: {
      clickAnim.restart()
      rippleAnim.restart()
    }
  }

  BarTooltip {
    target: root
    hovered: hov.hovered
    tooltipText: root.tooltipText
  }
}
