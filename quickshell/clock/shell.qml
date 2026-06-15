import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import "."

ShellRoot {
    property bool settingsOpen: false
    property string dialStyle: "dots"
    property bool showSeconds: true
    property string secondHandStyle: "hand"
    property bool showDate: true
    property bool slowRotate: false


    // ── clock state ──
    property date now: new Date()
    readonly property int clockHour: now.getHours() % 12
    readonly property int clockMinute: now.getMinutes()
    readonly property int clockSecond: now.getSeconds()

    // ── clock face style ──
    property string clockStyle: "cookie"
    property int cookieSides: 12
    property real cookieSize: 220
    property real digitalShapeOpacity: 0.5

    // ── timer / pomodoro ──
    property string digitalMode: "clock"     // clock | pomodoro
    property int timerRemaining: 0           // seconds
    property bool timerRunning: false
    property string pomodoroPhase: "work"    // work | break
    property int pomodoroCount: 0
    property int tingCount: 0
    readonly property int pomodoroWork: 25 * 60
    readonly property int pomodoroBreak: 5 * 60

    function saveConfig() {
        var cmd = "printf 'style=" + clockStyle +
            "\\nsides=" + cookieSides +
            "\\ndial=" + dialStyle +
            "\\nseconds=" + (showSeconds ? "true" : "false") +
            "\\nsecstyle=" + secondHandStyle +
            "\\ndate=" + (showDate ? "true" : "false") +
            "\\nrotate=" + (slowRotate ? "true" : "false") +
            "\\nshapeop=" + digitalShapeOpacity +
            "\\ndigmode=" + digitalMode +
            "\\n' > $HOME/.config/quickshell/clock/config"
        saveCfgProcess.command = ["bash", "-c", cmd]
        saveCfgProcess.running = true
    }

    Process {
        id: posReader
        command: ["bash", "-c",
            "file=\"$HOME/.config/quickshell/clock/pos\"\n" +
            "[ -f \"$file\" ] && cat \"$file\" || echo '60|48'"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var parts = data.split("|")
                if (parts.length === 2) {
                    win.margins.bottom = parseInt(parts[0].trim())
                    win.margins.right = parseInt(parts[1].trim())
                }
            }
        }
    }

    Process {
        id: cfgReader
        command: ["bash", "-c",
            "file=\"$HOME/.config/quickshell/clock/config\"\n" +
            "[ -f \"$file\" ] && cat \"$file\" || echo ''"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var line = data.trim()
                if (line.startsWith("style="))   clockStyle      = line.split("=")[1].trim()
                if (line.startsWith("sides="))    cookieSides     = parseInt(line.split("=")[1].trim())
                if (line.startsWith("dial="))     dialStyle       = line.split("=")[1].trim()
                if (line.startsWith("seconds="))  showSeconds     = line.split("=")[1].trim() === "true"
                if (line.startsWith("secstyle=")) secondHandStyle = line.split("=")[1].trim()
                if (line.startsWith("date="))     showDate        = line.split("=")[1].trim() === "true"
                if (line.startsWith("rotate="))   slowRotate      = line.split("=")[1].trim() === "true"
                if (line.startsWith("shapeop=")) digitalShapeOpacity = parseFloat(line.split("=")[1].trim())
                if (line.startsWith("digmode=")) {
                    digitalMode = line.split("=")[1].trim()
                    if (digitalMode === "pomodoro") { pomodoroPhase = "work"; timerRemaining = pomodoroWork }
                }


            }
        }
    }

    Process {
        id: savePos
        command: ["bash", "-c",
            "echo '" + win.margins.bottom + "|" + win.margins.right + "' > $HOME/.config/quickshell/clock/pos"]
        running: false
    }

    Process {
        id: saveCfgProcess
        running: false
    }









    // ── cookie polygon generator ──
    function generateCookiePoints(size, sides, amplitude) {
        var pts = []
        var cx = size / 2
        var cy = size / 2
        var radius = size / 2 - amplitude
        var steps = 120
        for (var i = 0; i <= steps; i++) {
            var angle = (i / steps) * 2 * Math.PI
            var rotatedAngle = angle * sides
            var wave = Math.sin(rotatedAngle) * amplitude
            var x = Math.cos(angle) * (radius + wave) + cx
            var y = Math.sin(angle) * (radius + wave) + cy
            pts.push(Qt.point(x, y))
        }
        return pts
    }

    // ── ClamShell shape generator with rounded corners ──
    function generateClamShellPoints(size) {
        // raw vertices from MaterialShapes.clamShell (normalized 0-1 space)
        var raw = [
            Qt.point(0.171, 0.841),
            Qt.point(-0.02, 0.5),
            Qt.point(0.17, 0.159),
            Qt.point(0.829, 0.159),
            Qt.point(1.02, 0.5),
            Qt.point(0.83, 0.841)
        ]
        // per-vertex corner rounding radii (in normalized units)
        var rounding = [0.12, 0.10, 0.12, 0.12, 0.10, 0.12]

        // normalize raw points to fit bounding box
        var minX = Infinity, maxX = -Infinity, minY = Infinity, maxY = -Infinity
        for (var i = 0; i < raw.length; i++) {
            minX = Math.min(minX, raw[i].x)
            maxX = Math.max(maxX, raw[i].x)
            minY = Math.min(minY, raw[i].y)
            maxY = Math.max(maxY, raw[i].y)
        }
        var pw = maxX - minX
        var ph = maxY - minY
        var side = Math.max(pw, ph)
        var offX = (side - pw) / 2 - minX
        var offY = (side - ph) / 2 - minY

        // scale factor from normalized to pixel coords
        var s = size / side

        // build scaled vertices and convert rounding radii to pixel distances
        var pts = []
        var radii = []
        for (var i = 0; i < raw.length; i++) {
            var x = (raw[i].x + offX) * s
            var y = (raw[i].y + offY) * s
            pts.push(Qt.point(x, y))
            radii.push(rounding[i] * s)
        }

        // generate output points with rounded corners
        var n = pts.length
        var result = []
        var arcSteps = 8

        for (var i = 0; i < n; i++) {
            var prev = pts[(i - 1 + n) % n]
            var curr = pts[i]
            var next = pts[(i + 1) % n]
            var r = radii[i]

            // edge from curr to prev (incoming direction)
            var dx1 = prev.x - curr.x
            var dy1 = prev.y - curr.y
            var len1 = Math.sqrt(dx1 * dx1 + dy1 * dy1)

            // edge from curr to next (outgoing direction)
            var dx2 = next.x - curr.x
            var dy2 = next.y - curr.y
            var len2 = Math.sqrt(dx2 * dx2 + dy2 * dy2)

            // clamp rounding to half the shorter edge
            var maxR = Math.min(len1, len2) * 0.49
            var rr = Math.min(r, maxR)

            if (rr < 0.5) {
                // sharp corner — just emit the vertex
                result.push(curr)
                continue
            }

            // offset points along each edge from the vertex
            var p1 = Qt.point(
                curr.x + dx1 / len1 * rr,
                curr.y + dy1 / len1 * rr
            )
            var p2 = Qt.point(
                curr.x + dx2 / len2 * rr,
                curr.y + dy2 / len2 * rr
            )

            // smooth arc between p1 and p2
            var cx = curr.x, cy = curr.y
            for (var j = 0; j <= arcSteps; j++) {
                var t = j / arcSteps
                // quadratic bezier: p1 → curr (control) → p2
                var bx = (1 - t) * (1 - t) * p1.x + 2 * (1 - t) * t * cx + t * t * p2.x
                var by = (1 - t) * (1 - t) * p1.y + 2 * (1 - t) * t * cy + t * t * p2.y
                result.push(Qt.point(bx, by))
            }
        }

        // stretch width
        var widthFactor = 1.15
        for (var i = 0; i < result.length; i++) {
            result[i] = Qt.point(
                (result[i].x - size / 2) * widthFactor + size / 2,
                result[i].y
            )
        }

        return result
    }

    function fmtTime(secs) {
        var m = Math.floor(secs / 60)
        var s = secs % 60
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    // ── Settings popup ──
    PanelWindow {
        id: settingsWin
        visible: settingsOpen

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        anchors.bottom: true
        anchors.right: true
        margins.bottom: 36
        margins.right: 6

        implicitWidth: 260
        implicitHeight: settingsCol.implicitHeight + 32
        color: "transparent"
        exclusiveZone: -1

        Rectangle {
            anchors.fill: parent
            color: "#0d0d0d"
            border.color: "#2a2a2a"
            border.width: 1
            radius: 8

            Column {
                id: settingsCol
                anchors.centerIn: parent
                spacing: 14
                width: parent.width - 24

                Text { text: "STYLE"; font.pixelSize: 9; font.letterSpacing: 2; color: "#555555" }
                Row {
                    spacing: 4
                    Repeater {
                        model: ["cookie", "digital"]
                        delegate: Rectangle {
                            width: 52; height: 24; radius: 4
                            color: clockStyle === modelData ? Theme.foreground : "#1a1a1a"
                            border.color: "#2a2a2a"; border.width: 1
                            Text { anchors.centerIn: parent; text: modelData.toUpperCase(); font.pixelSize: 8; font.letterSpacing: 1; color: clockStyle === modelData ? "#0d0d0d" : "#C5C9C7" }
                            MouseArea { anchors.fill: parent; onClicked: { clockStyle = modelData; saveConfig() } }
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: "#2a2a2a"; visible: clockStyle === "digital" }

                Text { text: "SHAPE OPACITY"; font.pixelSize: 9; font.letterSpacing: 2; color: "#555555"; visible: clockStyle === "digital" }
                Row { visible: clockStyle === "digital"; spacing: 4
                    Repeater {
                        model: [{label: "FULL", val: 1.0}, {label: "HALF", val: 0.5}, {label: "OFF", val: 0.0}]
                        delegate: Rectangle {
                            width: 46; height: 24; radius: 4
                            color: digitalShapeOpacity === modelData.val ? Theme.foreground : "#1a1a1a"
                            border.color: "#2a2a2a"; border.width: 1
                            Text { anchors.centerIn: parent; text: modelData.label; font.pixelSize: 7; font.letterSpacing: 1; color: digitalShapeOpacity === modelData.val ? "#0d0d0d" : "#C5C9C7" }
                            MouseArea { anchors.fill: parent; onClicked: { digitalShapeOpacity = modelData.val; saveConfig() } }
                        }
                    }
                }

                // ── cookie-only settings ──
                Rectangle { width: parent.width; height: 1; color: "#2a2a2a"; visible: clockStyle === "cookie" }

                Text { text: "SIDES"; font.pixelSize: 9; font.letterSpacing: 2; color: "#555555"; visible: clockStyle === "cookie" }
                Row { visible: clockStyle === "cookie"
                    spacing: 4
                    Repeater {
                        model: [6, 8, 10, 12, 16, 24]
                        delegate: Rectangle {
                            width: 32; height: 24; radius: 4
                            color: cookieSides === modelData ? Theme.foreground : "#1a1a1a"
                            border.color: "#2a2a2a"; border.width: 1
                            Text { anchors.centerIn: parent; text: modelData; font.pixelSize: 10; color: cookieSides === modelData ? "#0d0d0d" : "#C5C9C7" }
                            MouseArea { anchors.fill: parent; onClicked: { cookieSides = modelData; saveConfig() } }
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: "#2a2a2a"; visible: clockStyle === "cookie" }

                Text { text: "DIAL MARKS"; font.pixelSize: 9; font.letterSpacing: 2; color: "#555555"; visible: clockStyle === "cookie" }
                Row { visible: clockStyle === "cookie"
                    spacing: 4
                    Repeater {
                        model: ["dots", "numbers", "lines", "hide"]
                        delegate: Rectangle {
                            width: 46; height: 24; radius: 4
                            color: dialStyle === modelData ? Theme.foreground : "#1a1a1a"
                            border.color: "#2a2a2a"; border.width: 1
                            Text { anchors.centerIn: parent; text: modelData.toUpperCase(); font.pixelSize: 7; font.letterSpacing: 1; color: dialStyle === modelData ? "#0d0d0d" : "#C5C9C7" }
                            MouseArea { anchors.fill: parent; onClicked: { dialStyle = modelData; saveConfig() } }
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: "#2a2a2a"; visible: clockStyle === "cookie" }

                ToggleRow { visible: clockStyle === "cookie"; label: "SECOND HAND"; checked: showSeconds; onToggled: { showSeconds = !showSeconds; saveConfig() } }

                Text { text: "SECOND STYLE"; font.pixelSize: 9; font.letterSpacing: 2; color: "#555555"; visible: clockStyle === "cookie" }
                Row { visible: clockStyle === "cookie"
                    spacing: 4
                    Repeater {
                        model: ["hand", "dot"]
                        delegate: Rectangle {
                            width: 60; height: 24; radius: 4
                            color: secondHandStyle === modelData ? Theme.foreground : "#1a1a1a"
                            border.color: "#2a2a2a"; border.width: 1
                            Text { anchors.centerIn: parent; text: modelData.toUpperCase(); font.pixelSize: 8; font.letterSpacing: 1; color: secondHandStyle === modelData ? "#0d0d0d" : "#C5C9C7" }
                            MouseArea { anchors.fill: parent; onClicked: { secondHandStyle = modelData; saveConfig() } }
                        }
                    }
                }

                ToggleRow { visible: clockStyle === "cookie"; label: "SHOW DATE"; checked: showDate; onToggled: { showDate = !showDate; saveConfig() } }
                ToggleRow { visible: clockStyle === "cookie"; label: "SLOW ROTATE"; checked: slowRotate; onToggled: { slowRotate = !slowRotate; saveConfig() } }
            }

            component ToggleRow: Item {
                property string label: ""
                property bool checked: false
                signal toggled()
                implicitWidth: parent.width; implicitHeight: 22
                Text { text: parent.label; font.pixelSize: 9; font.letterSpacing: 2; color: "#555555"; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 44 }
                Rectangle {
                    width: 38; height: 22; radius: 11; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    color: parent.checked ? Theme.foreground : "#1a1a1a"
                    border.color: "#2a2a2a"; border.width: 1
                    Rectangle {
                        width: 16; height: 16; radius: 8
                        color: parent.parent.checked ? Theme.background : "#C5C9C7"
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.parent.checked ? parent.width - width - 3 : 3
                        Behavior on x { NumberAnimation { duration: 150 } }
                    }
                    MouseArea { anchors.fill: parent; onClicked: parent.parent.toggled() }
                }
            }
        }
    }

    // ── Main clock window ──
    PanelWindow {
        id: win

        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors.bottom: true
        anchors.right: true
        margins.bottom: 60
        margins.right: 48

        implicitWidth: mainCol.implicitWidth + 48
        implicitHeight: mainCol.implicitHeight + 32
        color: "transparent"
        exclusiveZone: -1

        property bool dragging: false
        property real dragStartX: 0
        property real dragStartY: 0
        property real dragStartMarginRight: 0
        property real dragStartMarginBottom: 0

        property var cookiePoints: generateCookiePoints(cookieSize, cookieSides, 4)
        property var clamShellPoints: generateClamShellPoints(cookieSize)

        Rectangle {
            anchors.fill: parent
            color: "transparent"

            Column {
                id: mainCol
                anchors.centerIn: parent
                spacing: 10

                // ── Clock face (cookie or digital, same bounds) ──
                Item {
                    implicitWidth: cookieSize
                    implicitHeight: cookieSize

                    // ── Digital ClamShell shape background ──
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        opacity: clockStyle === "digital" ? digitalShapeOpacity : 0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

                        ShapePath {
                            strokeWidth: 0
                            strokeColor: "transparent"
                            fillColor: Theme.background
                            pathHints: ShapePath.PathSolid & ShapePath.PathNonIntersecting

                            PathPolyline {
                                path: win.clamShellPoints
                            }
                        }
                    }

                    // ── Cookie Analog Clock ──
                    Item {
                        anchors.fill: parent
                        opacity: clockStyle === "cookie" ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

                        // cookie polygon (rotates independently)
                        Item {
                            id: cookieRotator
                            anchors.fill: parent

                            RotationAnimation on rotation {
                                running: slowRotate
                                from: 0
                                to: 360
                                duration: 60000
                                loops: Animation.Infinite
                                easing.type: Easing.Linear
                            }

                            Shape {
                                id: cookieShape
                                anchors.fill: parent
                                preferredRendererType: Shape.CurveRenderer

                                ShapePath {
                                    strokeWidth: 1
                                    strokeColor: Theme.fg(0.15)
                                    fillColor: Theme.background
                                    pathHints: ShapePath.PathSolid & ShapePath.PathNonIntersecting

                                    PathPolyline {
                                        path: win.cookiePoints
                                    }
                                }
                            }

                        }

                        // hour marks — dots
                        Repeater {
                            model: dialStyle === "dots" ? 12 : 0
                            delegate: Item {
                                required property int index
                                anchors.fill: parent
                                rotation: 360 / 12 * index
                                Rectangle {
                                    anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 18 }
                                    implicitWidth: index === 0 ? 7 : 5
                                    implicitHeight: index === 0 ? 7 : 5
                                    radius: index === 0 ? 3.5 : 2.5
                                    color: Theme.fg(0.6)
                                    opacity: index === 0 ? 0.9 : 0.5
                                }
                            }
                        }

                        // hour marks — numbers
                        Repeater {
                            model: dialStyle === "numbers" ? 12 : 0
                            delegate: Item {
                                id: numItem2
                                required property int index
                                anchors.fill: parent
                                rotation: 360 / 12 * (index + 1)
                                Item {
                                    anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 14 }
                                    implicitWidth: 28; implicitHeight: 20
                                    Text {
                                        anchors.centerIn: parent
                                        text: index + 1
                                        color: Theme.fg(0.7)
                                        font { pixelSize: 16; weight: Font.Black }
                                        rotation: -numItem2.rotation
                                    }
                                }
                            }
                        }

                        // hour marks — lines
                        Repeater {
                            model: dialStyle === "lines" ? 60 : 0
                            delegate: Item {
                                required property int index
                                anchors.fill: parent
                                rotation: 360 / 60 * index
                                Rectangle {
                                    anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 14 }
                                    implicitWidth: index % 5 === 0 ? 16 : 7
                                    implicitHeight: index % 5 === 0 ? 3 : 1.5
                                    radius: implicitHeight / 2
                                    color: Theme.fg(0.5)
                                    opacity: index % 5 === 0 ? 0.7 : 0.3
                                }
                            }
                        }

                        // hour hand
                        Item {
                            anchors.fill: parent
                            rotation: -90 + (360 / 12) * (clockHour + clockMinute / 60)

                            Behavior on rotation {
                                RotationAnimation {
                                    direction: RotationAnimation.Clockwise
                                    duration: 300
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.42, 1.67, 0.21, 0.90, 1, 1]
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width / 2 - 10
                                width: 60; height: 16; radius: 8
                                color: Theme.foreground
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width / 2 - 10
                                width: 60; height: 16; radius: 8
                                color: "transparent"
                                border.color: Theme.fg(0.6)
                                border.width: 1
                            }
                        }

                        // minute hand
                        Item {
                            anchors.fill: parent
                            rotation: -90 + (360 / 60) * clockMinute

                            Behavior on rotation {
                                RotationAnimation {
                                    direction: RotationAnimation.Clockwise
                                    duration: 300
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: [0.42, 1.67, 0.21, 0.90, 1, 1]
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width / 2 - 6
                                width: 82; height: 8; radius: 4
                                color: Theme.fg(0.7)
                            }
                        }

                        // second hand
                        Item {
                            id: secondHandItem
                            visible: showSeconds
                            anchors.fill: parent
                            rotation: -90 + (360 / 60) * clockSecond

                            Behavior on rotation {
                                RotationAnimation {
                                    direction: RotationAnimation.Clockwise
                                    duration: 1000
                                    easing.type: Easing.InOutQuad
                                }
                            }

                            // hand style: thin line only
                            Rectangle {
                                visible: secondHandStyle === "hand"
                                x: parent.width / 2
                                y: parent.height / 2 - 1.5
                                width: 82; height: 3; radius: 1.5
                                color: Theme.fg(0.55)
                            }

                            // dot style: just a circle
                            Rectangle {
                                visible: secondHandStyle === "dot"
                                x: parent.width / 2 + 74
                                y: parent.height / 2 - 8
                                width: 16; height: 16; radius: 8
                                color: Theme.foreground
                                opacity: 0.7
                            }
                        }

                        // center dot
                        Rectangle {
                            anchors.centerIn: parent
                            implicitWidth: 12; implicitHeight: 12; radius: 6
                            color: Theme.foreground
                            z: 10
                        }

                        // date bubble
                        Item {
                            visible: showDate
                            anchors { right: parent.right; bottom: parent.bottom; rightMargin: 6; bottomMargin: 6 }
                            implicitWidth: 44; implicitHeight: 44
                            z: 10

                            Rectangle {
                                anchors.fill: parent
                                radius: 14
                                color: Theme.fg(0.12)
                                border.color: Theme.fg(0.25)
                                border.width: 1.5
                            }

                            Text {
                                anchors.centerIn: parent
                                text: now.getDate()
                                color: Theme.fg(0.9)
                                font { pixelSize: 20; weight: Font.Black }
                            }
                        }
                    }

                    // ── Digital Clock / Pomodoro ──
                    Item {
                        anchors.fill: parent
                        opacity: clockStyle === "digital" ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

                        // ── Clock mode ──
                        Item {
                            id: clockView
                            width: parent.width
                            height: parent.height

                            Column {
                                y: (parent.height - 86) / 2
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 8

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: (now.getHours() < 10 ? "0" : "") + now.getHours() + ":" +
                                          (now.getMinutes() < 10 ? "0" : "") + now.getMinutes()
                                    color: Theme.foreground
                                    font { pixelSize: 64; weight: Font.Black }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: now.getDate() + " " + now.toLocaleDateString(Qt.locale(), "MMMM")
                                    color: Theme.fg(0.7)
                                    font { pixelSize: 14; weight: Font.Normal }
                                }
                            }
                        }

                            // ── Pomodoro mode ──
                        Item {
                            id: pomodoroView
                            width: parent.width
                            height: parent.height

                            Column {
                                y: (parent.height - 86) / 2 - 17
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 4

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 4

                                    Repeater {
                                        model: ["work", "break"]
                                        delegate: Rectangle {
                                            width: 28; height: 2; radius: 1
                                            color: pomodoroPhase === modelData ? Theme.foreground : Theme.fg(0.15)
                                        }
                                    }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "p" + (pomodoroCount + 1)
                                    color: Theme.fg(0.3)
                                    font { pixelSize: 7; letterSpacing: 1 }
                                }

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: {
                                        if (timerRemaining === 0 && !timerRunning) return "DONE"
                                        return fmtTime(timerRemaining)
                                    }
                                    color: Theme.foreground
                                    font { pixelSize: 64; weight: Font.Black }
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 8

                                    Rectangle {
                                        width: 64; height: 28; radius: 14
                                        color: timerRunning ? Theme.fg(0.15) : Theme.foreground
                                        border.width: 0
                                        clip: true

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: 14
                                            color: "white"
                                            opacity: mouseArea1.containsMouse ? (timerRunning ? 0.05 : 0.1) : 0
                                            Behavior on opacity { NumberAnimation { duration: 150 } }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: timerRunning ? "PAUSE" : "START"
                                            font { pixelSize: 9; letterSpacing: 1; weight: Font.Medium }
                                            color: timerRunning ? Theme.fg(0.6) : "#0d0d0d"
                                        }

                                        MouseArea {
                                            id: mouseArea1
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onPressed: parent.scale = 0.93
                                            onReleased: parent.scale = 1
                                            onClicked: {
                                                if (timerRemaining <= 0) {
                                                    pomodoroPhase = "work"
                                                    timerRemaining = pomodoroWork
                                                }
                                                timerRunning = !timerRunning
                                            }
                                        }
                                    }

                                    Rectangle {
                                        width: 64; height: 28; radius: 14
                                        color: "transparent"
                                        border.color: mouseArea2.containsMouse ? Theme.fg(0.5) : Theme.fg(0.3)
                                        border.width: 1
                                        clip: true

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: 14
                                            color: Theme.fg(0.3)
                                            opacity: mouseArea2.containsMouse ? 0.08 : 0
                                            Behavior on opacity { NumberAnimation { duration: 150 } }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "RESET"
                                            font { pixelSize: 9; letterSpacing: 1; weight: Font.Medium }
                                            color: mouseArea2.containsMouse ? Theme.foreground : Theme.fg(0.6)
                                        }

                                        MouseArea {
                                            id: mouseArea2
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onPressed: parent.scale = 0.93
                                            onReleased: parent.scale = 1
                                            onClicked: {
                                                timerRunning = false
                                                pomodoroPhase = "work"
                                                timerRemaining = pomodoroWork
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── Slide animations ──
                        ParallelAnimation {
                            id: slideToPomodoro
                            NumberAnimation { target: clockView; property: "y"; to: -20; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: clockView; property: "scale"; to: 0.85; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: clockView; property: "opacity"; to: 0; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: pomodoroView; property: "y"; to: 0; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: pomodoroView; property: "scale"; to: 1; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: pomodoroView; property: "opacity"; to: 1; duration: 250; easing.type: Easing.OutCubic }
                        }

                        ParallelAnimation {
                            id: slideToClock
                            NumberAnimation { target: pomodoroView; property: "y"; to: 20; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: pomodoroView; property: "scale"; to: 0.85; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: pomodoroView; property: "opacity"; to: 0; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: clockView; property: "y"; to: 0; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: clockView; property: "scale"; to: 1; duration: 250; easing.type: Easing.OutCubic }
                            NumberAnimation { target: clockView; property: "opacity"; to: 1; duration: 250; easing.type: Easing.OutCubic }
                        }

                        Component.onCompleted: {
                            pomodoroView.opacity = 0
                            pomodoroView.scale = 0.85
                            pomodoroView.y = 20
                        }
                    }
                }

            }

            // ── Dragging ──
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton | Qt.MiddleButton

                onPressed: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        win.dragging = true
                        win.dragStartX = mouse.x
                        win.dragStartY = mouse.y
                        win.dragStartMarginRight = win.margins.right
                        win.dragStartMarginBottom = win.margins.bottom
                    }
                    if (mouse.button === Qt.MiddleButton) {
                        settingsOpen = !settingsOpen
                    }
                }

                onPositionChanged: mouse => {
                    if (win.dragging) {
                        var dx = mouse.x - win.dragStartX
                        var dy = mouse.y - win.dragStartY
                        win.margins.right  = Math.max(0, win.dragStartMarginRight - dx)
                        win.margins.bottom = Math.max(0, win.dragStartMarginBottom - dy)
                    }
                }

                onWheel: wheel => {
                    if (clockStyle !== "digital") return
                    var modes = ["clock", "pomodoro"]
                    var idx = modes.indexOf(digitalMode)
                    var isUp = wheel.angleDelta.y > 0
                    var newMode = isUp
                        ? modes[(idx + 1) % modes.length]
                        : modes[(idx - 1 + modes.length) % modes.length]

                    if (newMode === "pomodoro") {
                        pomodoroView.y = 20
                        pomodoroView.scale = 0.85
                        pomodoroView.opacity = 0
                        digitalMode = "pomodoro"
                        slideToPomodoro.start()
                    } else {
                        clockView.y = -20
                        clockView.scale = 0.85
                        clockView.opacity = 0
                        digitalMode = "clock"
                        slideToClock.start()
                    }

                    if (digitalMode !== "pomodoro") {
                        tingTimer.running = false
                    } else if (timerRemaining === 0) {
                        pomodoroPhase = "work"
                        timerRemaining = pomodoroWork
                    }
                    saveConfig()
                }

                onReleased: mouse => {
                    if (mouse.button === Qt.RightButton) {
                        win.dragging = false
                        savePos.running = true
                    }
                }
            }

            Timer {
                interval: 1000
                running: true
                repeat: true
                onTriggered: now = new Date()
            }

            Timer {
                id: countdownTimer
                interval: 1000
                running: timerRunning
                repeat: true
                onTriggered: {
                    timerRemaining--
                    if (timerRemaining <= 0) {
                        timerRemaining = 0
                        timerRunning = false
                        if (digitalMode === "pomodoro") {
                            if (pomodoroPhase === "work") {
                                pomodoroPhase = "break"
                                timerRemaining = pomodoroBreak
                                pomodoroCount++
                            } else {
                                pomodoroPhase = "work"
                                timerRemaining = pomodoroWork
                            }
                            timerRunning = true
                        }
                        tingCount = 0
                        tingTimer.running = true
                    }
                }
            }

            Timer {
                id: tingTimer
                interval: 250
                repeat: true
                running: false
                onTriggered: {
                    if (tingCount >= 3) {
                        tingTimer.running = false
                        return
                    }
                    tingProcess.running = true
                    tingCount++
                }
            }

            Process {
                id: tingProcess
                command: ["paplay", "/usr/share/sounds/freedesktop/stereo/bell.oga"]
                running: false
            }
        }
    }
}
