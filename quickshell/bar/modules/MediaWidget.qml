import QtQuick
import QtQuick.Layouts
import ".."
import Quickshell
import Quickshell.Io

Item {
  id: root

  implicitHeight: 28
  implicitWidth: 155

  property bool hasPlayer: false
  property string trackTitle: ""
  property string trackArtist: ""
  property string trackAlbum: ""
  property bool isPlaying: false
  property double position: 0
  property double length: 0
  property double displayPos: 0
  property double pollTime: 0
  property double progress: length > 0 ? Math.min(displayPos / length, 1.0) : 0

  property string displayText: {
    if (!hasPlayer) return " No media"
    var parts = []
    if (trackTitle) parts.push(trackTitle)
    if (trackArtist) parts.push(trackArtist)
    return parts.join(" · ")
  }

  property string playerName: ""
  property string tooltipText: {
    if (!hasPlayer) return "No media playing"
    var parts = []
    if (trackTitle) parts.push(trackTitle)
    if (trackArtist) parts.push(trackArtist)
    return parts.join("\n")
  }

  Process {
    id: mprisProc
    command: ["bash", "-c",
      "p=$(playerctl -l 2>/dev/null | head -1); " +
      "if [ -z \"$p\" ]; then echo \"\"; exit; fi; " +
      "s=$(playerctl status 2>/dev/null); " +
      "t=$(playerctl metadata --format '{{title}}' 2>/dev/null); " +
      "a=$(playerctl metadata --format '{{artist}}' 2>/dev/null); " +
      "al=$(playerctl metadata --format '{{album}}' 2>/dev/null); " +
      "l=$(playerctl metadata mpris:length 2>/dev/null); " +
      "pos=$(playerctl position 2>/dev/null); " +
      "echo \"$s|$t|$a|$al|$l|$pos|$p\""
    ]
    stdout: SplitParser {
      onRead: function(line) {
        mprisProc.out = line.trim()
      }
    }
    onExited: {
      var raw = mprisProc.out
      mprisProc.out = ""
      if (!raw || raw === "") {
        root.hasPlayer = false
        return
      }
      var parts = raw.split("|")
      if (parts.length < 7) {
        root.hasPlayer = false
        return
      }
      root.trackTitle = parts[1] || ""
      root.trackArtist = parts[2] || ""
      root.trackAlbum = parts[3] || ""
      root.playerName = parts[6] || ""

      if (!root.trackTitle && !root.trackArtist) {
        root.hasPlayer = false
        root.isPlaying = false
        root.length = 0
        root.position = 0
        return
      }

      root.hasPlayer = true
      root.isPlaying = parts[0] === "Playing"
      var lenUsec = parseFloat(parts[4]) || 0
      root.length = lenUsec / 1000000
      root.position = parseFloat(parts[5]) || 0
      root.displayPos = root.position
      root.pollTime = Date.now()
    }
    property string out: ""
  }

  Timer {
    interval: 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      mprisProc.out = ""
      mprisProc.running = true
    }
  }

  Timer {
    interval: 50
    running: root.hasPlayer && root.isPlaying
    repeat: true
    onRunningChanged: { if (running) root.pollTime = Date.now() }
    onTriggered: {
      var now = Date.now()
      root.displayPos = root.position + (now - root.pollTime) / 1000
      root.displayPos = Math.min(root.displayPos, root.length)
    }
  }

  HoverHandler { id: hover }

  RowLayout {
    id: content
    anchors.centerIn: parent
    spacing: 0

    Item {
      id: ringArea
      width:  20
      height: 20
      Layout.leftMargin: -4.5
      Layout.rightMargin: 4

      Canvas {
        id: ring
        anchors.fill: parent
        antialiasing: true

        property real ringProgress: root.progress
        property bool active: root.hasPlayer
        property color themeColor: Theme.foreground
        property real amplitude: 0.8
        property int numWaves: 8
        property real phase: 0

        onPaint: {
          var ctx = getContext("2d")
          ctx.clearRect(0, 0, width, height)
          var cx = width / 2
          var cy = height / 2
          var baseR = width / 2 - 2
          var lineW = 1.5
          var gapAngle = 0.05
          var totalAngle = Math.PI * 2 - gapAngle
          var steps = 80

          ctx.lineWidth = lineW

          // track
          ctx.beginPath()
          ctx.arc(cx, cy, baseR, -Math.PI / 2 + gapAngle / 2, -Math.PI / 2 + totalAngle + gapAngle / 2)
          ctx.strokeStyle = Theme.fg(0.2)
          ctx.stroke()

          if (active && ringProgress > 0) {
            var startA = -Math.PI / 2 + gapAngle / 2
            var endA = startA + totalAngle * ringProgress
            var progressArc = endA - startA
            var thresh = Math.PI / 4
            var globalFadeIn = progressArc <= thresh ? 0 : Math.min((progressArc - thresh) / (Math.PI / 6), 1)
            var fadeOutStart = 310 * Math.PI / 180
            var fadeOutRange = 30 * Math.PI / 180
            var globalFadeOut = progressArc <= fadeOutStart ? 1 : Math.max(0, 1 - (progressArc - fadeOutStart) / fadeOutRange)
            var globalFade = Math.min(globalFadeIn, globalFadeOut)
            var endTaper = Math.PI / 12

            ctx.beginPath()
            ctx.moveTo(cx + baseR * Math.cos(startA), cy + baseR * Math.sin(startA))
            for (var i = 0; i <= steps; i++) {
              var t = i / steps
              var a = startA + progressArc * t
              var waveAmp = amplitude * globalFade
              var startTaper = Math.min((a - startA) / endTaper, 1)
              var endTaper2 = Math.min((endA - a) / endTaper, 1)
              var taper = Math.min(startTaper, endTaper2)
              var wave = waveAmp * taper * Math.sin(a * numWaves + phase)
              var pr = baseR + wave
              ctx.lineTo(cx + pr * Math.cos(a), cy + pr * Math.sin(a))
            }
            ctx.strokeStyle = Theme.foreground
            ctx.lineCap = "round"
            ctx.stroke()


          }
        }

        onRingProgressChanged: requestPaint()
        onActiveChanged: requestPaint()
        onThemeColorChanged: requestPaint()
        onPhaseChanged: requestPaint()
      }

      Timer {
        interval: 50
        running: root.hasPlayer
        repeat: true
        onTriggered: ring.phase += 0.15
      }

      Text {
        anchors.centerIn: parent
        text: "music_off"
        color: Theme.foreground
        font.family: "Material Symbols Rounded"
        font.pixelSize: 10
        visible: !hasPlayer
      }

      Text {
        anchors.centerIn: parent
        text: "music_note"
        color: Theme.foreground
        font.family: "Material Symbols Rounded"
        font.pixelSize: 10
        visible: hasPlayer
        opacity: hasPlayer && isPlaying ? (ringHover.hovered ? 0 : 1) : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
      }

      Text {
        anchors.centerIn: parent
        text: "play_arrow"
        color: Theme.foreground
        font.family: "Material Symbols Rounded"
        font.pixelSize: 10
        visible: hasPlayer
        opacity: hasPlayer && !isPlaying ? (ringHover.hovered ? 0 : 1) : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
      }

      Text {
        anchors.centerIn: parent
        text: "pause"
        color: Theme.foreground
        font.family: "Material Symbols Rounded"
        font.pixelSize: 10
        visible: hasPlayer
        opacity: hasPlayer && isPlaying && ringHover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
      }

      Text {
        anchors.centerIn: parent
        text: "play_arrow"
        color: Theme.foreground
        font.family: "Material Symbols Rounded"
        font.pixelSize: 10
        visible: hasPlayer
        opacity: hasPlayer && !isPlaying && ringHover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 150 } }
      }

      HoverHandler {
        id: ringHover
        cursorShape: Qt.PointingHandCursor
      }

      TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: if (root.hasPlayer) mprisCmd.run("playerctl play-pause")
      }

      TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: if (root.hasPlayer) mprisCmd.run("playerctl next")
      }
    }

    Item {
      clip: true
      width: 120
      height: 28

      Row {
        id: scrollRow
        spacing: 8
        visible: root.hasPlayer
        anchors.verticalCenter: parent.verticalCenter

        Text {
          text: root.displayText
          color: Theme.foreground
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSize
          font.weight: Theme.fontWeight
        }

        Text {
          text: root.displayText
          color: Theme.foreground
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSize
          font.weight: Theme.fontWeight
        }
      }

      Text {
        text: root.displayText
        color: Theme.foreground
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Theme.fontWeight
        anchors {
          left: parent.left
          verticalCenter: parent.verticalCenter
        }
        visible: !root.hasPlayer
      }

      NumberAnimation {
        target: scrollRow
        property: "x"
        from: 0
        to: -(scrollRow.implicitWidth / 2)
        duration: Math.max(6000, scrollRow.implicitWidth * 20)
        loops: Animation.Infinite
        running: root.hasPlayer && (scrollRow.implicitWidth / 2) > 120 && !hover.hovered
      }
    }
  }

  CommandRunner {
    id: mprisCmd
  }

  BarTooltip {
    target: root
    hovered: hover.hovered
    tooltipText: root.tooltipText
  }
}
