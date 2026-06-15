import QtQuick
import ".."
import Quickshell
import Quickshell.Io

// Replicates waybar network module – polls iwconfig/ip every 3s
Item {
  id: root
  implicitWidth:  ico.implicitWidth
  implicitHeight: 28

  property string ssid:       ""
  property int    signal:     0    // 0-100
  property bool   ethernet:   false
  property bool   connected:  false
  property string iface:      ""
  property string ipAddr:     ""
  property string frequency:  ""

  readonly property var wifiIcons: ["signal_wifi_0_bar","network_wifi_1_bar","network_wifi_2_bar","network_wifi_3_bar","signal_wifi_4_bar"]

  property string displayIcon: {
    if (!connected)  return "signal_wifi_off"
    if (ethernet)    return "lan"
    // map signal 0-100 → index 0-4
    var idx = Math.min(4, Math.floor(signal / 22))
    return wifiIcons[idx]
  }

  property string tooltipText: {
    if (!connected) return "Network\nDisconnected"
    if (ethernet) {
      var ethLines = ["Ethernet", "Connected"]
      if (iface !== "") ethLines.push("Interface: " + iface)
      return ethLines.join("\n")
    }

    var wifiLines = [ssid !== "" ? ssid : "Wi-Fi"]
    if (signal > 0) wifiLines.push("Signal: " + signal + "%")
    if (frequency !== "") wifiLines.push("Frequency: " + frequency)
    if (iface !== "") wifiLines.push("Interface: " + iface)
    return wifiLines.join("\n")
  }

  Process {
    id: netProc
    command: ["bash","-c",
      "IFACE=$(ip route get 1.1.1.1 2>/dev/null | awk '{for (i=1; i<=NF; i++) if ($i==\"dev\") {print $(i+1); exit}}'); " +
      "IPADDR=$(ip -o -4 addr show dev \"$IFACE\" 2>/dev/null | awk '{split($4,a,\"/\"); print a[1]; exit}'); " +
      "if [ -n \"$IFACE\" ] && iw dev \"$IFACE\" link 2>/dev/null | grep -q '^Connected'; then " +
      "  LINK=$(iw dev \"$IFACE\" link 2>/dev/null); " +
      "  SSID=$(printf '%s\n' \"$LINK\" | sed -n 's/^\\s*SSID: //p' | head -1); " +
      "  SIG=$(printf '%s\n' \"$LINK\" | awk '/signal:/ {print int($2); exit}'); " +
      "  FREQ=$(printf '%s\n' \"$LINK\" | awk '/freq:/ {print $2 \" MHz\"; exit}'); " +
      "  QUAL=$(awk -v sig=\"$SIG\" 'BEGIN{q=int((sig+110)*100/70); if(q<0)q=0; if(q>100)q=100; print q}'); " +
      "  printf 'WIFI\\t%s\\t%s\\t%s\\t%s\\t%s\\n' \"$SSID\" \"$QUAL\" \"$FREQ\" \"$IFACE\" \"$IPADDR\"; " +
      "elif [ -n \"$IFACE\" ] && ip link show dev \"$IFACE\" 2>/dev/null | grep -q 'state UP'; then " +
      "  printf 'ETHERNET\\t%s\\t%s\\n' \"$IFACE\" \"$IPADDR\"; " +
      "else echo NONE; fi"
    ]
    running: false
    stdout: SplitParser {
      onRead: function(line) { netProc.result = line.trim() }
    }
    onExited: {
      var r = netProc.result
      if (r.startsWith("ETHERNET\t")) {
        var ethParts = r.split("\t")
        root.ethernet = true; root.connected = true; root.ssid = ""; root.signal = 100
        root.iface = ethParts[1] || ""; root.ipAddr = ethParts[2] || ""; root.frequency = ""
      } else if (r.startsWith("WIFI\t")) {
        var parts = r.split("\t")
        root.ethernet  = false; root.connected = true
        root.ssid      = parts[1] || ""
        root.signal    = parseInt(parts[2]) || 0
        root.frequency = parts[3] || ""
        root.iface     = parts[4] || ""
        root.ipAddr    = parts[5] || ""
      } else {
        root.connected = false; root.ethernet = false; root.ssid = ""; root.signal = 0
        root.iface = ""; root.ipAddr = ""; root.frequency = ""
      }
      netProc.result = ""
    }
    property string result: ""
  }

  Timer {
    interval: 300
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: { netProc.result = ""; netProc.running = true }
  }

  BarIcon {
    id: ico
    anchors.centerIn: parent
    icon:        root.displayIcon
    tooltipText: root.tooltipText
    clickCommand: "omarchy-launch-wifi"
  }
}
