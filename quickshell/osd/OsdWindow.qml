import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

PanelWindow {
  id: win

  required property var modelData
  screen: modelData

  readonly property int hideDelay: 2000

  property bool   showing:     false
  property bool   _visible:    false
  property string osdType:     "volume"
  property int    osdValue:    50
  property bool   osdMuted:    false
  property string mediaAction: "play"
  property string mediaTitle:  ""
  property string mediaArtist: ""

  readonly property bool isMedia: osdType === "media"

  anchors.right:  true
  anchors.top:    true
  anchors.bottom: true
  implicitWidth:  win.cardW
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  exclusiveZone: 0
  color: "transparent"
  visible: _visible

  property color background: "#0f0b05"
  property color foreground: "#c3a983"
  property color accent:     "#c3a983"

  function fg(a) { return Qt.rgba(foreground.r, foreground.g, foreground.b, a) }
  function ac(a) { return Qt.rgba(accent.r,     accent.g,     accent.b,     a) }

  function applyColors(colors) {
    if (colors.background) win.background = colors.background
    if (colors.foreground) win.foreground = colors.foreground
    if (colors.accent)     win.accent     = colors.accent
  }

  function applyThemePayload(payload) {
    try {
      var data = JSON.parse(payload)
      win.applyColors(data.colors || {})
    } catch (error) {
      console.warn("osd theme payload parse failed:", error)
    }
  }

  property var _themeIpc: IpcHandler {
    target: "omarchyTheme"

    function apply(payload: string): void {
      win.applyThemePayload(payload)
    }
  }

  Process {
    id: pipeReader
    command: ["bash", "-c", "mkfifo /tmp/qs-osd-pipe 2>/dev/null; stdbuf -oL cat /tmp/qs-osd-pipe 2>/dev/null || true"]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = line.trim().split(":")
        if (parts.length < 2) return
        var type = parts[0]
        win.osdType = type
        if (type === "volume") {
          if (parts[1] === "muted") { win.osdMuted = true }
          else { win.osdMuted = false; win.osdValue = parseInt(parts[1]) || 0 }
        } else if (type === "brightness") {
          win.osdMuted = false
          win.osdValue = parseInt(parts[1]) || 0
        } else if (type === "mic") {
          win.osdMuted = (parts[1] === "muted")
          win.osdValue = win.osdMuted ? 0 : 100
        } else if (type === "media") {
          win.mediaAction = parts[1] || "play"
          win.mediaTitle  = parts[2] || ""
          win.mediaArtist = parts[3] || ""
        }
        win.show()
      }
    }
    onExited: running = true
    Component.onCompleted: running = true
  }

  Process {
    id: volPoll
    command: ["bash", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ | awk '{printf \"%d:%d\\n\", $2*100, ($3==\"[MUTED]\"?1:0)}'"]
    stdout: SplitParser {
      onRead: function(line) {
        if (win.osdType !== "volume") return
        var parts = line.trim().split(":")
        if (parts.length < 2) return
        win.osdValue = parseInt(parts[0]) || 0
        win.osdMuted = parseInt(parts[1]) > 0
      }
    }
  }

  Process {
    id: brightPoll
    command: ["bash", "-c", "echo $(( $(brightnessctl get) * 100 / $(brightnessctl max) ))"]
    stdout: SplitParser {
      onRead: function(line) {
        if (win.osdType !== "brightness") return
        win.osdValue = parseInt(line.trim()) || 0
      }
    }
  }

  Process {
    id: micPoll
    command: ["bash", "-c", "wpctl get-volume @DEFAULT_AUDIO_SOURCE@ | awk '{printf \"%d\", ($3==\"[MUTED]\"?1:0)}'"]
    stdout: SplitParser {
      onRead: function(line) {
        if (win.osdType !== "mic") return
        win.osdMuted = parseInt(line.trim()) > 0
      }
    }
  }

  Timer {
    id: pollTimer
    interval: 30
    repeat: true
    running: win.showing
    triggeredOnStart: true
    onTriggered: {
      var proc
      if (win.osdType === "volume") proc = volPoll
      else if (win.osdType === "brightness") proc = brightPoll
      else if (win.osdType === "mic") proc = micPoll
      else return
      proc.running = false
      proc.running = true
    }
  }

  Timer {
    id: hideTimer
    interval: win.hideDelay
    repeat: false
    onTriggered: {
      win.showing = false
      shrinkTimer.restart()
    }
  }

  Timer {
    id: shrinkTimer
    interval: 350
    repeat: false
    onTriggered: win._visible = false
  }

  function show() {
    _visible = true
    showing  = true
    hideTimer.restart()
  }

  readonly property int cardW:     64
  readonly property int trackW:    22
  readonly property int trackLen:  180
  readonly property int handleW:   32
  readonly property int handleH:   4
  readonly property int thumbGap:  4

  Item {
    anchors.fill: parent
    clip: true

    Item {
      id: card
      width:  win.cardW
      height: (win.isMedia ? mediaLayout.implicitHeight : col.implicitHeight) + 20
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.rightMargin: win.showing ? 0 : -(win.cardW + 40)

      Behavior on anchors.rightMargin {
        NumberAnimation { duration: 350; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.38, 1.21, 0.22, 1.00, 1, 1] }
      }

      opacity: win.showing ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: 200 } }

      Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.rightMargin: -1
        topLeftRadius: 14
        bottomLeftRadius: 14
        topRightRadius: 0
        bottomRightRadius: 0
        color: Qt.rgba(win.background.r, win.background.g, win.background.b, 1)
        border.color: win.fg(0.15)
        border.width: 1
      }

      ColumnLayout {
        id: col
        anchors.centerIn: parent
        spacing: 0
        visible: !win.isMedia

        Text {
          Layout.alignment: Qt.AlignHCenter
          text: {
            if (win.osdType === "volume") {
              if (win.osdMuted)       return String.fromCodePoint(0xF0581)
              if (win.osdValue < 33)  return String.fromCodePoint(0xF057F)
              if (win.osdValue < 57)  return String.fromCodePoint(0xF0580)
              return String.fromCodePoint(0xF057E)
            } else if (win.osdType === "brightness") {
              if (win.osdValue < 30)  return String.fromCodePoint(0xF00DE)
              if (win.osdValue < 70)  return String.fromCodePoint(0xF00DF)
              return String.fromCodePoint(0xF00E0)
            } else if (win.osdType === "mic") {
              return win.osdMuted ? String.fromCodePoint(0xF036D) : String.fromCodePoint(0xF036C)
            }
            return ""
          }
          font.family:    "JetBrainsMono Nerd Font Propo"
          font.pixelSize: 18
          color: win.osdMuted ? "#f38ba8" : win.ac(1)
          bottomPadding: 2
        }

        Text {
          Layout.alignment: Qt.AlignHCenter
          visible:          win.osdType !== "mic"
          text:             win.osdMuted ? "Muted" : win.osdValue + "%"
          color:            win.osdMuted ? "#f38ba8" : win.fg(0.85)
          font.family:      "Adwaita Sans"
          font.pixelSize:   10
          font.weight:      Font.Medium
          bottomPadding:    12
        }

        Text {
          Layout.alignment: Qt.AlignHCenter
          visible:          win.osdType === "mic"
          text:             win.osdMuted ? "Muted" : "Active"
          color:            win.osdMuted ? "#f38ba8" : win.fg(0.85)
          font.family:      "Adwaita Sans"
          font.pixelSize:   10
          font.weight:      Font.Medium
          bottomPadding:    12
        }

        Item {
          Layout.alignment: Qt.AlignHCenter
          width:  win.trackW
          height: win.trackLen

          readonly property real gap:      win.thumbGap
          property real animPct: 0.5

          Behavior on animPct {
            NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
          }

          readonly property real rawPct: Math.min(1, Math.max(0, win.osdValue / 100))
          onRawPctChanged: animPct = rawPct

          readonly property real usable:   height - 2 * gap - win.handleH
          readonly property real handleY:  gap + (1 - animPct) * usable
          readonly property real activeY:  handleY + win.handleH + gap
          readonly property real activeH:  Math.max(0, height - activeY - gap)
          readonly property real inactiveH: Math.max(0, handleY - gap)

          onHandleYChanged: trackCanvas.requestPaint()

          Canvas {
            id: trackCanvas
            anchors.fill: parent

            onPaint: {
              var ctx = getContext("2d")
              var w = width
              var h = height
              ctx.clearRect(0, 0, w, h)

              function drawPill(x, y, pw, ph, rTop, rBot, color) {
                if (ph <= 0.5) return
                var maxR = ph / 2
                rTop = Math.min(rTop, maxR)
                rBot = Math.min(rBot, maxR)
                ctx.fillStyle = color
                ctx.beginPath()
                ctx.moveTo(x + rTop, y)
                ctx.lineTo(x + pw - rTop, y)
                ctx.arcTo(x + pw, y, x + pw, y + rTop, rTop)
                ctx.lineTo(x + pw, y + ph - rBot)
                ctx.arcTo(x + pw, y + ph, x + pw - rBot, y + ph, rBot)
                ctx.lineTo(x + rBot, y + ph)
                ctx.arcTo(x, y + ph, x, y + ph - rBot, rBot)
                ctx.lineTo(x, y + rTop)
                ctx.arcTo(x, y, x + rTop, y, rTop)
                ctx.closePath()
                ctx.fill()
              }

              var inactCol = win.osdMuted ? Qt.rgba(0.95, 0.23, 0.53, 0.35) : win.fg(0.18)
              var actCol   = win.osdMuted ? "#f38ba8" : win.ac(1)

              var blendInact = Math.min(1, parent.inactiveH / 16)
              var blendAct   = Math.min(1, parent.activeH / 16)
              var inactRBot  = 8 - 5 * blendInact
              var actRTop    = 8 - 5 * blendAct

              drawPill(0, 0, w, parent.inactiveH, 8, inactRBot, inactCol)
              drawPill(0, parent.activeY, w, parent.activeH, actRTop, 8, actCol)

            }
          }

          Text {
            x: (parent.width - contentWidth) / 2
            y: 6 - height / 2
            text: "●"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 4
            color: win.fg(0.5)
            visible: parent.inactiveH > 8
          }



          Rectangle {
            x:      -(win.handleW - parent.width) / 2
            y:      parent.handleY
            width:  win.handleW
            height: win.handleH
            radius: win.handleH / 2
            color:  win.osdMuted ? "#f38ba8" : win.fg(1)
            Behavior on color { ColorAnimation  { duration: 150 } }
          }
        }
      }

      ColumnLayout {
        id: mediaLayout
        anchors.centerIn: parent
        spacing: 6
        visible: win.isMedia

        Text {
          Layout.alignment: Qt.AlignHCenter
          text: {
            if (win.mediaAction === "play")  return String.fromCodePoint(0xF04B)
            if (win.mediaAction === "pause") return String.fromCodePoint(0xF04C)
            if (win.mediaAction === "next")  return String.fromCodePoint(0xF051)
            if (win.mediaAction === "prev")  return String.fromCodePoint(0xF048)
            return String.fromCodePoint(0xF04B)
          }
          font.family:    "JetBrainsMono Nerd Font Propo"
          font.pixelSize: 18
          color:          win.ac(1)
        }

        Item {
          Layout.alignment: Qt.AlignHCenter
          implicitWidth:  12
          implicitHeight: mediaTitle.implicitWidth

          Text {
            id: mediaTitle
            anchors.centerIn: parent
            text:    win.mediaTitle || "Unknown"
            rotation: -90
            font.family: "Adwaita Sans"
            font.pixelSize: 11
            font.weight: Font.Medium
            color:   win.fg(1)
          }
        }
      }
    }
  }
}
