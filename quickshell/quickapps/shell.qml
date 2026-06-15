import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
  id: root

  property var apps: []
  property int selectedIndex: 0
  readonly property var selectedApp: apps.length ? apps[selectedIndex] : null

  property color background: "#1e1e2e"
  property color foreground: "#cdd6f4"
  property color accent:     "#89b4fa"
  property color muted:      "#6c7086"

  function fg(a) { return Qt.rgba(foreground.r, foreground.g, foreground.b, a) }
  function bg(a) { return Qt.rgba(background.r, background.g, background.b, a) }
  function ac(a) { return Qt.rgba(accent.r,     accent.g,     accent.b,     a) }

  function applyThemeColors(colors) {
    if (colors.background) root.background = colors.background
    if (colors.foreground) root.foreground = colors.foreground
    if (colors.accent)     root.accent     = colors.accent
    if (colors.color8)     root.muted      = colors.color8
  }

  function applyThemePayload(payload) {
    try {
      var data = JSON.parse(payload)
      root.applyThemeColors(data.colors || {})
    } catch (error) {
      console.warn("quickapps theme payload parse failed:", error)
    }
  }

  IpcHandler {
    target: "omarchyTheme"

    function apply(payload: string): void {
      root.applyThemePayload(payload)
    }
  }

  function navigate(step) {
    if (!apps.length) return
    selectedIndex = (selectedIndex + step + apps.length) % apps.length
  }

  function launchSelected() {
    if (!selectedApp) return
    launchProc.command = ["sh", "-c", "setsid -f " + selectedApp.exec + " >/dev/null 2>&1"]
    launchProc.running = true
  }

  function dismiss() {
    closeAnim.start()
  }

  property var _appProc: Process {
    id: appProc
    command: ["bash", "-c", "cat ~/.config/omarchy-quickapps/apps.json 2>/dev/null"]
    stdout: SplitParser {
      onRead: function(line) { appProc.buf += line }
    }
    onExited: {
      try {
        root.apps = JSON.parse(appProc.buf).apps || []
      } catch(e) { console.log("parse error:", e) }
      appProc.buf = ""
    }
    property string buf: ""
    Component.onCompleted: running = true
  }

  Process {
    id: launchProc
    running: false
    onExited: Qt.quit()
  }

  SequentialAnimation {
    id: closeAnim
    ParallelAnimation {
      NumberAnimation { target: sheet; property: "x"; to: -sheet.width; duration: 200; easing.type: Easing.InCubic }
      NumberAnimation { target: scrim; property: "opacity"; to: 0; duration: 200 }
    }
    ScriptAction { script: Qt.quit() }
  }

  PanelWindow {
    id: panel
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickapps"

    Rectangle {
      id: scrim
      anchors.fill: parent
      color: "#000000"
      opacity: 0
      Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
      Component.onCompleted: opacity = 0.5

      MouseArea {
        anchors.fill: parent
        onClicked: root.dismiss()
      }
    }

    Item {
      id: sheet
      x: -width
      width: 80
      height: Math.min(apps.length * 60 + 16, parent.height * 0.7)
      y: (parent.height - height) / 2

      Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
      Component.onCompleted: x = 0

      Rectangle {
        anchors.fill: parent
        color: root.bg(1)
        topRightRadius: 12
        bottomRightRadius: 12

        MouseArea {
          anchors.fill: parent
          onClicked: function(e) { e.accepted = true }
        }

        ListView {
          id: listView
          y: 8
          width: parent.width
          height: parent.height - 16
          model: root.apps
          currentIndex: root.selectedIndex
          spacing: 4
          interactive: false
          highlightMoveDuration: 200
          highlightResizeDuration: 200
          highlightFollowsCurrentItem: true

          highlight: Item {
            Rectangle {
              anchors.fill: parent
              anchors.leftMargin: 8
              anchors.rightMargin: 8
              anchors.topMargin: 2
              anchors.bottomMargin: 2
              radius: 10
              color: "transparent"
              border.color: root.accent
              border.width: 2
            }
          }

          delegate: Item {
            required property var modelData
            required property int index

            width: listView.width
            height: 52

            Rectangle {
              anchors.fill: parent
              anchors.margins: 2
              radius: 10
              color: ma.containsMouse ? root.fg(0.08) : "transparent"
              Behavior on color { ColorAnimation { duration: 100 } }
            }

            Image {
              id: iconImg
              anchors.centerIn: parent
                width: 32
                height: 32
              source: modelData.icon || ""
              sourceSize.width: 64
              sourceSize.height: 64
              asynchronous: true
              fillMode: Image.PreserveAspectFit
              smooth: true
              visible: status === Image.Ready
            }

            Text {
              anchors.centerIn: parent
              visible: iconImg.status !== Image.Ready
              text: (modelData.name || "?").charAt(0).toUpperCase()
              color: root.foreground
              font.family: "JetBrainsMono Nerd Font Propo"
              font.pixelSize: 18
              font.weight: Font.Medium
            }

            MouseArea {
              id: ma
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onEntered: root.selectedIndex = index
              onClicked: { root.selectedIndex = index; root.launchSelected() }
            }
          }
        }
      }
    }

    Item {
      anchors.fill: parent
      focus: true
      Keys.onPressed: function(e) {
        if (e.key === Qt.Key_Escape || e.key === Qt.Key_Q) {
          root.dismiss(); e.accepted = true
        } else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) {
          root.navigate(1); e.accepted = true
        } else if (e.key === Qt.Key_Up || e.key === Qt.Key_K) {
          root.navigate(-1); e.accepted = true
        } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
          root.launchSelected(); e.accepted = true
        } else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
          var i = e.key - Qt.Key_1
          if (i < root.apps.length) { root.selectedIndex = i; root.launchSelected() }
          e.accepted = true
        }
      }
    }
  }
}
