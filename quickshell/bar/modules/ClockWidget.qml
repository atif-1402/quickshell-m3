import QtQuick
import ".."
import QtQuick.Controls
import Quickshell
import Quickshell.Io

// Replicates waybar clock module
// Left-click: toggle format  Right-click: omarchy-tz-select  Tooltip: calendar (plain date grid)
Item {
  id: root

  implicitWidth: timeText.implicitWidth + 14
  implicitHeight: 28

  property bool showAlt: false

  // ── live time ────────────────────────────────────────────────
  property date now: new Date()

  Timer {
    interval: 1000
    running: true
    repeat: true
    onTriggered: root.now = new Date()
  }

  // ── format helpers ───────────────────────────────────────────
  function pad(n) { return n < 10 ? "0" + n : String(n) }

  readonly property string timeStr: pad(now.getHours()) + ":" + pad(now.getMinutes())

  readonly property var months: ["January","February","March","April","May","June",
                                  "July","August","September","October","November","December"]
  readonly property var days:   ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]

  readonly property string dateStr: now.getDate() + " " + months[now.getMonth()] +
                                    " " + days[now.getDay()] + "  " + now.getFullYear()

  // ── visuals ──────────────────────────────────────────────────
  Rectangle {
    anchors.fill: parent
    anchors.topMargin:    2
    anchors.bottomMargin: 2
    radius: 24
    color: hov.hovered ? Theme.groupHover : "transparent"
    Behavior on color { ColorAnimation { duration: 150 } }
  }

  Text {
    id: timeText
    anchors.centerIn: parent
    text: root.showAlt ? root.dateStr : root.timeStr
    color: Theme.foreground
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    font.weight: Theme.fontWeight
  }

  HoverHandler { id: hov }

  CommandRunner {
    id: runner
  }

  // left-click: toggle format
  TapHandler {
    acceptedButtons: Qt.LeftButton
    onTapped: root.showAlt = !root.showAlt
  }

  // right-click: tz-select
  TapHandler {
    acceptedButtons: Qt.RightButton
    onTapped: runner.run("omarchy-launch-floating-terminal-with-presentation omarchy-tz-select")
  }

  // ── tooltip calendar ─────────────────────────────────────────
  // ToolTip {
  //   visible: hov.hovered
  //   delay: 500

  //   background: Rectangle {
  //     color: Theme.tooltipBg
  //     radius: 6
  //     border.color: Theme.tooltipBorder
  //     border.width: 1
  //   }

  //   contentItem: CalendarGrid {
  //     now: root.now
  //   }
  //   leftPadding: 12
  //   rightPadding: 12
  //   topPadding: 8
  //   bottomPadding: 8
  // }
}
