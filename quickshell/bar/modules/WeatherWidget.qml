import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Replicates custom/weather – calls omarchy's weather.sh every 60s
// Returns JSON: { "text": "⛅", "class": "..." }
// CSS: font-size 14px, margin-right 1.5px; .unavailable hides it
Item {
  id: root
  implicitWidth:  visible ? Math.max(12, ico.implicitWidth) + 5 : 0
  implicitHeight: 28

  property string weatherText: ""
  property bool   unavailable: weatherText === ""

  visible: !unavailable

  Process {
    id: weatherProc
    command: ["bash","-c", "$OMARCHY_PATH/default/waybar/weather.sh 2>/dev/null || echo ''"]
    running: false
    stdout: SplitParser {
      onRead: function(line) { weatherProc.out += line }
    }
    onExited: {
      try {
        var obj = JSON.parse(weatherProc.out.trim())
        root.weatherText = obj.text || ""
      } catch(e) {
        root.weatherText = ""
      }
      weatherProc.out = ""
    }
    property string out: ""
  }

  Timer {
    interval: 60000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { weatherProc.out = ""; weatherProc.running = true }
  }

  CommandRunner {
    id: runner
  }

  Text {
    id: ico
    anchors.centerIn: parent
    text: root.weatherText
    color: Theme.foreground
    font.family: Theme.fontFamily
    font.pixelSize: 11
  }

  HoverHandler { id: hov }

  TapHandler {
    onTapped: runner.run("notify-send -u low \"$(omarchy-weather-status)\"")
  }
}
