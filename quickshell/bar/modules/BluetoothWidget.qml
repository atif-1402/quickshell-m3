import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Replicates waybar bluetooth module
Item {
  id: root
  implicitWidth:  ico.implicitWidth
  implicitHeight: 28

  property bool   btOn:          false
  property bool   connected:     false
  property int    numConnected:  0
  property string connectedDevices: ""

  property string displayIcon: {
    if (!btOn)     return "bluetooth_disabled"
    if (connected) return "bluetooth_connected"
    return "bluetooth" 
  }

  property string tooltipText: {
    if (connected)
      return "󰂱  " + numConnected + "   connected\n\n" + connectedDevices
    return "Bluetooth\nNo devices connected"
  }

  Process {
    id: btProc
    command: ["bash","-c",
      "if bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; then " +
      "  OUT=''; COUNT=0; SEP=''; " +
      "  while IFS= read -r line; do " +
      "    MAC=$(printf '%s\n' \"$line\" | awk '{print $2}'); " +
      "    NAME=${line#Device $MAC }; " +
      "    [ -z \"$MAC\" ] && continue; " +
      "    BAT=$(bluetoothctl info \"$MAC\" 2>/dev/null | awk -F'[()]' '/Battery Percentage/ {gsub(/[^0-9]/,\"\",$2); print $2; exit}'); " +
      "    ITEM=\"$NAME\"; " +
      "    [ -n \"$BAT\" ] && ITEM=\"$ITEM  $BAT%\"; " +
      "    OUT=\"$OUT$SEP$ITEM\"; SEP=$'\\037'; COUNT=$((COUNT+1)); " +
      "  done < <(bluetoothctl devices Connected 2>/dev/null); " +
      "  printf 'ON\\t%s\\t%s\\n' \"$COUNT\" \"$OUT\"; " +
      "else echo OFF; fi"
    ]
    running: false
    stdout: SplitParser {
      onRead: function(line) { btProc.result = line.trim() }
    }
    onExited: {
      var r = btProc.result
      if (r === "OFF" || r === "") {
        root.btOn = false; root.connected = false; root.numConnected = 0; root.connectedDevices = ""
      } else if (r.startsWith("ON\t")) {
        root.btOn = true
        var parts = r.split("\t")
        root.numConnected = parseInt(parts[1]) || 0
        root.connected    = root.numConnected > 0
        root.connectedDevices = parts.slice(2).join("\t").split("\u001f").join("\n ")
      }
      btProc.result = ""
    }
    property string result: ""
  }

  Timer {
    interval: 300
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { btProc.result = ""; btProc.running = true }
  }

  BarIcon {
    id: ico
    anchors.centerIn: parent
    icon:        root.displayIcon
    tooltipText: root.tooltipText
    clickCommand: "omarchy-launch-bluetooth"
  }
}
