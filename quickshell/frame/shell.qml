import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
    id: root
    property string frameColor: "#1e1e2e"
    property int frameRadius: 20
    property int borderWidth: 2

    function clampNumber(value, fallback, min, max) {
        var number = Number(value)
        if (!isFinite(number))
            return fallback
        return Math.max(min, Math.min(max, Math.round(number)))
    }

    function applyConfig(text) {
        if (text === "")
            return

        try {
            var config = JSON.parse(text)
            frameRadius = clampNumber(config.radius, frameRadius, 0, 128)
            borderWidth = clampNumber(config.borderWidth, borderWidth, 1, 64)
        } catch (error) {
            console.warn("Failed to parse frame/config.json:", error)
        }
    }

    function activeFullscreenOnScreen(screen) {
        var toplevel = ToplevelManager.activeToplevel
        if (toplevel === null || !toplevel.fullscreen)
            return false

        for (var i = 0; i < toplevel.screens.length; i++) {
            if (toplevel.screens[i] === screen)
                return true
        }

        return false
    }

    function applyThemePayload(payload) {
        try {
            var data = JSON.parse(payload)
            var colors = data.colors || {}
            if (colors.background)
                root.frameColor = colors.background
        } catch (error) {
            console.warn("frame theme payload parse failed:", error)
        }
    }

    IpcHandler {
        target: "omarchyTheme"

        function apply(payload: string): void {
            root.applyThemePayload(payload)
        }
    }

    FileView {
        id: configFile
        path: "/home/atif/.config/quickshell/frame/config.json"
        watchChanges: true
        printErrors: false
        onLoaded: root.applyConfig(text().trim())
        onFileChanged: reload()
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panel
            property var modelData
            property bool frameVisible: !root.activeFullscreenOnScreen(modelData)
            screen: modelData

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}

            Canvas {
                anchors.fill: parent
                visible: panel.frameVisible
                property string frameColor: root.frameColor
                property int frameRadius: root.frameRadius
                property int borderWidth: root.borderWidth
                onFrameColorChanged: requestPaint()
                onFrameRadiusChanged: requestPaint()
                onBorderWidthChanged: requestPaint()

                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    var r = frameRadius
                    var b = borderWidth
                    var w = width
                    var h = height

                    ctx.fillStyle = frameColor
                    ctx.fillRect(0, 0, w, h)

                    ctx.globalCompositeOperation = "destination-out"
                    var inner = Math.max(0, r - b)
                    ctx.beginPath()
                    ctx.moveTo(r, b)
                    ctx.lineTo(w - r, b)
                    ctx.arcTo(w - b, b, w - b, r, inner)
                    ctx.lineTo(w - b, h - r)
                    ctx.arcTo(w - b, h - b, w - r, h - b, inner)
                    ctx.lineTo(r, h - b)
                    ctx.arcTo(b, h - b, b, h - r, inner)
                    ctx.lineTo(b, r)
                    ctx.arcTo(b, b, r, b, inner)
                    ctx.closePath()
                    ctx.fill()

                    ctx.globalCompositeOperation = "source-over"
                }
            }
        }
    }
}
