import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "."

Item {
  id: root
  Layout.fillWidth: true
  implicitHeight: col.implicitHeight

  property real   cpuPercent:  0
  property real   ramPercent:  0
  property string ramUsed:     "0"
  property string ramTotal:    "0"
  property real   diskPercent: 0
  property string diskUsed:    "0"
  property string diskTotal:   "0"
  property string netDown:     "0 B/s"
  property string netUp:       "0 B/s"
  property real   _prevRx:     0
  property real   _prevTx:     0

  Process {
    id: statsProc
    command: ["bash", "-c", "CPU=$(top -bn1 | grep 'Cpu(s)' | awk '{print $2}' | cut -d'%' -f1); RAM=$(free -m | awk 'NR==2{printf \"%s %s %s\", $2, $3, ($3/$2)*100}'); DISK=$(df -BG / | awk 'NR==2{gsub(/G/,\"\",$2); gsub(/G/,\"\",$3); printf \"%s %s %s\", $2, $3, ($3/$2)*100}'); IFACE=$(ip route | grep default | awk '{print $5}'); RX=$(cat /sys/class/net/$IFACE/statistics/rx_bytes 2>/dev/null || echo 0); TX=$(cat /sys/class/net/$IFACE/statistics/tx_bytes 2>/dev/null || echo 0); echo $CPU; echo $RAM; echo $DISK; echo $RX; echo $TX"]
    stdout: SplitParser {
      onRead: function(line) { statsProc.lines.push(line.trim()) }
    }
    onExited: {
      var l = statsProc.lines
      if (l.length >= 5) {
        root.cpuPercent = parseFloat(l[0]) || 0
        var ram = l[1].split(" ")
        root.ramTotal   = ram[0] || "0"
        root.ramUsed    = ram[1] || "0"
        root.ramPercent = parseFloat(ram[2]) || 0
        var disk = l[2].split(" ")
        root.diskTotal   = disk[0] || "0"
        root.diskUsed    = disk[1] || "0"
        root.diskPercent = parseFloat(disk[2]) || 0
        var rx = parseFloat(l[3]) || 0
        var tx = parseFloat(l[4]) || 0
        if (root._prevRx > 0) {
          root.netDown = formatBytes((rx - root._prevRx) / 2) + "/s"
          root.netUp   = formatBytes((tx - root._prevTx) / 2) + "/s"
        }
        root._prevRx = rx
        root._prevTx = tx
      }
      statsProc.lines = []
    }
    property var lines: []
  }

  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { statsProc.lines = []; statsProc.running = true }
  }

  function formatBytes(b) {
    if (b < 1024)    return Math.round(b) + " B"
    if (b < 1048576) return (b / 1024).toFixed(1) + " KB"
    return (b / 1048576).toFixed(1) + " MB"
  }

  function barColor(pct) {
    if (pct >= 90) return "#f38ba8"
    if (pct >= 70) return "#fab387"
    return Theme.foreground
  }

  ColumnLayout {
    id: col
    anchors { left: parent.left; right: parent.right }
    spacing: 10

    Text {
      text: "System"
      color: Theme.fg(0.5)
      font.family: Theme.fontFamily
      font.pixelSize: 10
      font.weight: Font.Medium
    }

    StatBar {
      label:    "CPU"
      value:    root.cpuPercent
      detail:   Math.round(root.cpuPercent) + "%"
      barColor: root.barColor(root.cpuPercent)
    }

    StatBar {
      label:    "RAM"
      value:    root.ramPercent
      detail:   root.ramUsed + " / " + root.ramTotal + " MB"
      barColor: root.barColor(root.ramPercent)
    }

    StatBar {
      label:    "Disk"
      value:    root.diskPercent
      detail:   root.diskUsed + " / " + root.diskTotal + " GB"
      barColor: root.barColor(root.diskPercent)
    }

    RowLayout {
      Layout.fillWidth: true
      Text {
        text: "Net"
        color: Theme.fg(0.5)
        font.family: Theme.fontFamily
        font.pixelSize: 11
        Layout.preferredWidth: 40
      }
      Item { Layout.fillWidth: true }
      Text {
        text: "↓ " + root.netDown
        color: Theme.fg(0.7)
        font.family: Theme.fontFamily
        font.pixelSize: 11
      }
      Text {
        text: "  ↑ " + root.netUp
        color: Theme.fg(0.5)
        font.family: Theme.fontFamily
        font.pixelSize: 11
      }
    }
  }
}