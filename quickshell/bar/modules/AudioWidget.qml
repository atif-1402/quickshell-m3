import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Replicates waybar pulseaudio module – uses pactl to read default sink
Item {
  id: root
  implicitWidth:  ico.implicitWidth
  implicitHeight: 28

  property int    volume:   50
  property bool   muted:    false
  property string portType: "default"   // "headphone", "headset", "default"

  property string displayIcon: {
    if (muted) return "volume_off"
    if (portType === "headphone") return "headphones"
    if (portType === "headset")   return "earbuds_2"
    // default: low/mid/high
    if (volume < 33)  return "volume_mute"
    if (volume < 57)  return "volume_down"
    return "volume_up"
  }

  property string tooltipText: "Playing at " + volume + "%"

  Process {
    id: audioProc
    command: ["bash","-c",
      "pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -oP '[0-9]+(?=%)' | head -1; " +
      "pactl get-sink-mute   @DEFAULT_SINK@ 2>/dev/null | awk '{print $2}'; " +
      "pactl list sinks 2>/dev/null | grep -A80 \"Name: $(pactl get-default-sink)\" | grep 'Active Port' | awk '{print $NF}'"
    ]
    running: false
    stdout: SplitParser {
      onRead: function(line) { audioProc.lines.push(line.trim()) }
    }
    onExited: {
      if (audioProc.lines.length >= 2) {
        root.volume = parseInt(audioProc.lines[0]) || 0
        root.muted  = (audioProc.lines[1] === "yes")
        var port    = audioProc.lines[2] || ""
        if (port.includes("headphone"))   root.portType = "headphone"
        else if (port.includes("headset")) root.portType = "headset"
        else                               root.portType = "default"
      }
      audioProc.lines = []
    }
    property var lines: []
  }

  Timer {
    interval: 300
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { audioProc.lines = []; audioProc.running = true }
  }

  CommandRunner {
    id: volCmd
  }

  Process {
    id: osdPipe
    command: ["bash", "-c", "echo \"volume:$(wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{printf \"%d\", $2 * 100}')\" > /tmp/qs-osd-pipe"]
    running: false
  }

  BarIcon {
    id: ico
    anchors.centerIn: parent
    iconSize: 12
    icon:        root.displayIcon
    tooltipText: root.tooltipText
    clickCommand: "omarchy-launch-audio"
    rightClickCommand: "pamixer -t"
  }

  WheelHandler {
    target: root
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: function(event) {
      var dir = event.angleDelta.y > 0
      volCmd.run("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 1%" + (dir ? "+" : "-"))
      root.volume = Math.max(0, Math.min(100, root.volume + (dir ? 1 : -1)))
      osdPipe.running = true
    }
  }
}
