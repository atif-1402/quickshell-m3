import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import QtQuick.Controls

PanelWindow {
    id: win

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    color: "transparent"
    exclusiveZone: -1

    property string fg: "#C5C9C7"
    property string accent: "#8ba4b0"
    property string bg: "#090E13"
    property string fontFamily: "JetBrainsMono Nerd Font"
    property var themes: []
    property var filteredThemes: []
    property int currentIndex: 0
    property string currentThemeName: ""
    property string searchText: ""

    property int sliceWidth: 90
    property int expandedWidth: 520
    property int sliceHeight: 340
    property int skewOffset: 28
    property int sliceSpacing: -win.skewOffset + 8
    property real outlineInset: 1

    function normalizedThemeName(name) {
        return String(name).toLowerCase().replace(/[_\s]+/g, "-")
    }

    function isCurrentTheme(theme) {
        if (!theme || currentThemeName === "") return false
        var current = normalizedThemeName(currentThemeName)
        return normalizedThemeName(theme.name) === current || normalizedThemeName(theme.display) === current
    }

    function updateFiltered() {
        var s = searchText.toLowerCase()
        var arr = []
        for (var i = 0; i < themes.length; i++) {
            if (themes[i].name.toLowerCase().indexOf(s) !== -1)
                arr.push(themes[i])
        }
        filteredThemes = arr
        var idx = Math.max(0, Math.min(arr.length - 1, currentIndex))
        currentIndex = idx
        listView.currentIndex = idx
        listView.positionViewAtIndex(idx, ListView.Center)
    }

    function applySelectedTheme() {
        var t = filteredThemes[currentIndex]
        if (!t) return
        themeApplier.command = ["bash", "-c", "omarchy-theme-set " + t.name]
        themeApplier.running = true
        quitTimer.start()
    }

    function moveSelection(delta) {
        if (filteredThemes.length === 0) return
        currentIndex = Math.max(0, Math.min(filteredThemes.length - 1, currentIndex + delta))
        listView.currentIndex = currentIndex
    }

    Timer {
        id: quitTimer
        interval: 500
        onTriggered: Qt.quit()
    }

    Process {
        id: colorReader
        command: ["bash", "-c",
            "file=\"$HOME/.config/omarchy/current/theme/colors.toml\"\n" +
            "fg=$(grep '^foreground' \"$file\" | cut -d'\"' -f2)\n" +
            "accent=$(grep '^accent' \"$file\" | cut -d'\"' -f2)\n" +
            "bg=$(grep '^background' \"$file\" | cut -d'\"' -f2)\n" +
            "echo \"$fg|$accent|$bg\""]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var p = data.trim().split("|")
                if (p.length === 3) {
                    win.fg = p[0].trim()
                    win.accent = p[1].trim()
                    win.bg = p[2].trim()
                }
            }
        }
    }

    // Read current theme name
    Process {
        id: currentThemeReader
        command: ["bash", "-c",
            "cat $HOME/.config/omarchy/current/theme.name 2>/dev/null || " +
            "cat $HOME/.config/omarchy/current/theme/theme.toml 2>/dev/null | grep '^name' | cut -d'\"' -f2 || " +
            "basename $(readlink $HOME/.config/omarchy/current/theme 2>/dev/null) 2>/dev/null || echo ''"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var n = data.trim()
                if (n) {
                    win.currentThemeName = n
                }
            }
        }
    }

    Process {
        id: themeScanner
        command: ["bash", "-c",
            "USER_DIR=\"$HOME/.config/omarchy/themes\"\n" +
            "DEFAULT_DIR=\"${OMARCHY_PATH:-}/themes\"\n" +
            "declare -A seen\n" +
            "emit_theme() {\n" +
            "  local theme_path=$1\n" +
            "  [ -d \"$theme_path\" ] || return\n" +
            "  name=$(basename \"$theme_path\")\n" +
            "  [ \"${seen[$name]}\" ] && return\n" +
            "  seen[$name]=1\n" +
            "  preview=\"\"\n" +
            "  [ -f \"$theme_path/preview.png\" ] && preview=\"$theme_path/preview.png\"\n" +
            "  [ -z \"$preview\" ] && [ -f \"$theme_path/preview.jpg\" ] && preview=\"$theme_path/preview.jpg\"\n" +
            "  if [ -z \"$preview\" ] && [ -d \"$theme_path/backgrounds\" ]; then\n" +
            "    f=$(ls -1 \"$theme_path/backgrounds/\" 2>/dev/null | head -n1)\n" +
            "    [ -n \"$f\" ] && preview=\"$theme_path/backgrounds/$f\"\n" +
            "  fi\n" +
            "  if [ -z \"$preview\" ] && [ -n \"$DEFAULT_DIR\" ] && [ -d \"$DEFAULT_DIR/$name\" ]; then\n" +
            "    dpath=\"$DEFAULT_DIR/$name\"\n" +
            "    [ -f \"$dpath/preview.png\" ] && preview=\"$dpath/preview.png\"\n" +
            "    [ -z \"$preview\" ] && [ -f \"$dpath/preview.jpg\" ] && preview=\"$dpath/preview.jpg\"\n" +
            "    if [ -z \"$preview\" ] && [ -d \"$dpath/backgrounds\" ]; then\n" +
            "      f=$(ls -1 \"$dpath/backgrounds/\" 2>/dev/null | head -n1)\n" +
            "      [ -n \"$f\" ] && preview=\"$dpath/backgrounds/$f\"\n" +
            "    fi\n" +
            "  fi\n" +
            "  echo \"$name|$preview\"\n" +
            "}\n" +
            "scan() {\n" +
            "  local dir=$1\n" +
            "  [ -d \"$dir\" ] || return\n" +
            "  for theme_path in \"$dir\"/*/; do\n" +
            "    emit_theme \"$theme_path\"\n" +
            "  done\n" +
            "}\n" +
            "scan \"$USER_DIR\"\n" +
            "scan \"$DEFAULT_DIR\""]
        running: true
        stdout: SplitParser {
            onRead: data => {
                var line = data.trim()
                if (!line) return
                var parts = line.split("|")
                var name = parts[0]
                var preview = parts[1] || ""
                var display = name.replace(/_/g, " ").replace(/-/g, " ")
                    .replace(/\b\w/g, c => c.toUpperCase())
                var arr = win.themes.slice()
                arr.push({ name: name, display: display, preview: preview })
                win.themes = arr
                win.updateFiltered()
            }
        }
    }

    Process {
        id: themeApplier
        running: false
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)

        focus: true

        Keys.onEscapePressed: Qt.quit()
        Keys.onLeftPressed: {
            win.moveSelection(-1)
        }
        Keys.onRightPressed: {
            win.moveSelection(1)
        }
        Keys.onReturnPressed: {
            win.applySelectedTheme()
        }
        Keys.onEnterPressed: win.applySelectedTheme()
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Backspace && win.searchText !== "") {
                searchInput.text = searchInput.text.slice(0, -1)
                event.accepted = true
            } else if (event.text.length === 1 && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                searchInput.text += event.text
                event.accepted = true
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Qt.quit()
        }

        // Top search
        Item {
            id: topBar
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: parent.height / 2 - win.sliceHeight / 2 - 56
            width: win.expandedWidth
            height: 32

            // Search box
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                width: 300
                height: 28
                radius: 0
                color: Qt.rgba(0, 0, 0, searchInput.text !== "" ? 0.34 : 0.22)
                border.color: searchInput.text !== "" || searchInput.activeFocus ? win.accent : Qt.rgba(1, 1, 1, 0.14)
                border.width: 1

                MouseArea { anchors.fill: parent; onClicked: searchInput.forceActiveFocus() }

                Text {
                    visible: searchInput.text === ""
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    text: "search..."
                    font.family: win.fontFamily
                    font.pixelSize: 10
                    font.letterSpacing: 2
                    color: Qt.rgba(1, 1, 1, 0.5)
                    horizontalAlignment: Text.AlignLeft
                    verticalAlignment: Text.AlignVCenter
                }

                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    font.family: win.fontFamily
                    font.pixelSize: 11
                    font.letterSpacing: 2
                    color: win.fg
                    selectionColor: win.accent
                    selectedTextColor: win.bg
                    clip: true
                    horizontalAlignment: TextInput.AlignLeft
                    verticalAlignment: Text.AlignVCenter
                    onTextChanged: {
                        win.searchText = text
                        win.updateFiltered()
                    }
                    Keys.onLeftPressed: win.moveSelection(-1)
                    Keys.onRightPressed: win.moveSelection(1)
                    Keys.onReturnPressed: win.applySelectedTheme()
                    Keys.onEnterPressed: win.applySelectedTheme()
                    Keys.onEscapePressed: {
                        if (text !== "") { text = "" }
                        else Qt.quit()
                    }
                }
            }
        }

        // Theme name + count
        Text {
            id: themeName
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: parent.height / 2 + win.sliceHeight / 2 + 18
            text: win.filteredThemes[win.currentIndex]
                ? win.filteredThemes[win.currentIndex].display.toUpperCase()
                : ""
            font.family: win.fontFamily
            font.pixelSize: 13
            font.letterSpacing: 3
            font.weight: Font.Bold
            color: win.fg
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: themeName.bottom
            anchors.topMargin: 8
            text: "  navigate   󰌑 apply   esc close   " + win.filteredThemes.length + " themes"
            font.family: win.fontFamily
            font.pixelSize: 9
            font.letterSpacing: 2
            color: Qt.rgba(1, 1, 1, 0.35)
        }

        // Carousel
        ListView {
            id: listView
            anchors.centerIn: parent
            width: parent.width
            height: win.sliceHeight

            orientation: ListView.Horizontal
            model: win.filteredThemes.length
            spacing: win.sliceSpacing
            clip: false

            currentIndex: win.currentIndex
            onCurrentIndexChanged: win.currentIndex = currentIndex

            highlightFollowsCurrentItem: true
            highlightMoveDuration: 280
            highlight: Item {}
            preferredHighlightBegin: (width - win.expandedWidth) / 2
            preferredHighlightEnd: (width + win.expandedWidth) / 2
            highlightRangeMode: ListView.StrictlyEnforceRange

            header: Item { width: (listView.width - win.expandedWidth) / 2; height: 1 }
            footer: Item { width: (listView.width - win.expandedWidth) / 2; height: 1 }

            boundsBehavior: Flickable.StopAtBounds
            flickDeceleration: 1500
            maximumFlickVelocity: 3000

            MouseArea {
                anchors.fill: parent
                propagateComposedEvents: true
                onWheel: w => {
                    if (w.angleDelta.y > 0 || w.angleDelta.x > 0)
                        win.currentIndex = Math.max(0, win.currentIndex - 1)
                    else
                        win.currentIndex = Math.min(win.filteredThemes.length - 1, win.currentIndex + 1)
                    listView.currentIndex = win.currentIndex
                }
                onPressed: mouse => { mouse.accepted = false }
                onReleased: mouse => { mouse.accepted = false }
                onClicked: mouse => { mouse.accepted = false }
            }

            delegate: Item {
                id: del
                property var theme: win.filteredThemes[index] || null
                property bool isCurrent: index === win.currentIndex
                property bool isActive: win.isCurrentTheme(theme)
                property bool isHovered: ma.containsMouse

                width: isCurrent ? win.expandedWidth : win.sliceWidth
                height: listView.height
                z: isCurrent ? 10 : 0

                Behavior on width {
                    NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                }

                readonly property real skAbs: Math.abs(win.skewOffset)
                readonly property real topLeft: win.skewOffset >= 0 ? skAbs : 0
                readonly property real topRight: win.skewOffset >= 0 ? width : width - skAbs
                readonly property real botRight: win.skewOffset >= 0 ? width - skAbs : width
                readonly property real botLeft: win.skewOffset >= 0 ? 0 : skAbs
                readonly property real rEff: 0
                readonly property real slantSx: botLeft - topLeft
                readonly property real slantLen: Math.max(0.001, Math.sqrt(slantSx * slantSx + height * height))
                readonly property real rUx: rEff * slantSx / slantLen
                readonly property real rUy: rEff * height / slantLen
                readonly property real tlInX: topLeft + rUx
                readonly property real tlInY: rUy
                readonly property real tlOutX: topLeft + rEff
                readonly property real trInX: topRight - rEff
                readonly property real trOutX: topRight + rUx
                readonly property real trOutY: rUy
                readonly property real brInX: botRight - rUx
                readonly property real brInY: height - rUy
                readonly property real brOutX: botRight - rEff
                readonly property real blInX: botLeft + rEff
                readonly property real blOutX: botLeft - rUx
                readonly property real blOutY: height - rUy
                readonly property real outlineTopLeft: topLeft + win.outlineInset
                readonly property real outlineTopRight: topRight - win.outlineInset
                readonly property real outlineBotRight: botRight - win.outlineInset
                readonly property real outlineBotLeft: botLeft + win.outlineInset

                Item {
                    id: maskItem
                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    layer.smooth: true
                    layer.samples: isCurrent ? 4 : 0
                    layer.textureSize: isCurrent ? Qt.size(width * 1.5, height * 1.5) : Qt.size(width, height)
                    Shape {
                        anchors.fill: parent
                        antialiasing: true
                        ShapePath {
                            fillColor: "white"; strokeColor: "transparent"
                            startX: del.tlOutX; startY: 0
                            PathLine { x: del.trInX; y: 0 }
                            PathQuad { x: del.trOutX; y: del.trOutY; controlX: del.topRight; controlY: 0 }
                            PathLine { x: del.brInX; y: del.brInY }
                            PathQuad { x: del.brOutX; y: del.height; controlX: del.botRight; controlY: del.height }
                            PathLine { x: del.blInX; y: del.height }
                            PathQuad { x: del.blOutX; y: del.blOutY; controlX: del.botLeft; controlY: del.height }
                            PathLine { x: del.tlInX; y: del.tlInY }
                            PathQuad { x: del.tlOutX; y: 0; controlX: del.topLeft; controlY: 0 }
                        }
                    }
                }

                // Shadow
                Shape {
                    z: -1
                    x: isCurrent ? 3 : 1
                    y: isCurrent ? 6 : 3
                    width: parent.width; height: parent.height
                    opacity: isCurrent ? 0.4 : 0.2
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    ShapePath {
                        fillColor: "#000"; strokeColor: "transparent"
                        startX: del.tlOutX; startY: 0
                        PathLine { x: del.trInX; y: 0 }
                        PathQuad { x: del.trOutX; y: del.trOutY; controlX: del.topRight; controlY: 0 }
                        PathLine { x: del.brInX; y: del.brInY }
                        PathQuad { x: del.brOutX; y: del.height; controlX: del.botRight; controlY: del.height }
                        PathLine { x: del.blInX; y: del.height }
                        PathQuad { x: del.blOutX; y: del.blOutY; controlX: del.botLeft; controlY: del.height }
                        PathLine { x: del.tlInX; y: del.tlInY }
                        PathQuad { x: del.tlOutX; y: 0; controlX: del.topLeft; controlY: 0 }
                    }
                }

                Item {
                    id: imgContainer
                    anchors.fill: parent

                    Image {
                        anchors.fill: parent
                        source: del.theme && del.theme.preview ? "file://" + del.theme.preview : ""
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        mipmap: true
                        asynchronous: true
                        cache: true
                        sourceSize.width: 720
                        sourceSize.height: 480
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                    }

                    // Fallback bg
                    Rectangle {
                        anchors.fill: parent
                        color: Qt.rgba(0.1, 0.12, 0.14, 1)
                        visible: !del.theme || del.theme.preview === ""
                        Text {
                            anchors.centerIn: parent
                            text: del.theme ? del.theme.display.substring(0, 1).toUpperCase() : ""
                            font.family: win.fontFamily
                            font.pixelSize: 48
                            font.weight: Font.Bold
                            color: Qt.rgba(1, 1, 1, 0.6)
                        }
                    }

                    // Dim overlay
                    Rectangle {
                        anchors.fill: parent
                        color: Qt.rgba(0, 0, 0, isCurrent ? 0 : (isHovered ? 0.15 : 0.45))
                        Behavior on color { ColorAnimation { duration: 200 } }
                    }

                    layer.enabled: true
                    layer.smooth: true
                    layer.samples: isCurrent ? 4 : 0
                    layer.textureSize: isCurrent ? Qt.size(width * 1.5, height * 1.5) : Qt.size(width, height)
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: maskItem
                        maskThresholdMin: 0.5
                        maskThresholdMax: 1.0
                        maskSpreadAtMin: 0.06
                        maskSpreadAtMax: 0.06
                    }
                }

                // Inset vector outline avoids clipped edges while staying crisp.
                Shape {
                    visible: isCurrent
                    anchors.fill: parent
                    antialiasing: true
                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: win.accent
                        strokeWidth: 2
                        startX: del.outlineTopLeft; startY: win.outlineInset
                        PathLine { x: del.outlineTopRight; y: win.outlineInset }
                        PathLine { x: del.outlineBotRight; y: del.height - win.outlineInset }
                        PathLine { x: del.outlineBotLeft; y: del.height - win.outlineInset }
                        PathLine { x: del.outlineTopLeft; y: win.outlineInset }
                    }
                }

                Text {
                    visible: del.isActive
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 6
                    anchors.rightMargin: win.skewOffset - 20
                    text: "󰞑"
                    font.family: win.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    color: win.accent
                    opacity: 0.95
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (isCurrent) {
                            if (!del.theme) return
                            themeApplier.command = ["bash", "-c", "omarchy-theme-set " + del.theme.name]
                            themeApplier.running = true
                            quitTimer.start()
                        } else {
                            win.currentIndex = index
                            listView.currentIndex = index
                        }
                    }
                }
            }
        }
    }
}
