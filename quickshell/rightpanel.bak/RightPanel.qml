import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

PanelWindow {
  id: panel

  readonly property int panelWidth: 320
  readonly property int barHeight:  28

  property bool open: true
  function toggle() { open = !open }

  anchors.right:  true
  anchors.top:    true
  anchors.bottom: true

  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  exclusiveZone: open ? panelWidth : 0
  implicitWidth: open ? panelWidth : 1
  color: "transparent"
  visible: true

  Item {
    anchors.fill: parent
    clip: true

    Item {
      id: slider
      width:  panel.panelWidth
      height: parent.height
      x: panel.open ? 0 : panel.panelWidth

      Behavior on x {
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
      }

      Rectangle {
        anchors.fill:      parent
        anchors.topMargin: 0
        color:             Theme.background
        radius:            0
      }

      Flickable {
        anchors {
          top:          parent.top
          left:         parent.left
          right:        parent.right
          bottom:       parent.bottom
          topMargin:    panel.barHeight 
          leftMargin:   16
          rightMargin:  16
          bottomMargin: 16
        }
        contentHeight: contentCol.implicitHeight
        clip: true

        ColumnLayout {
          id: contentCol
          width: parent.width
          spacing: 16

          MusicWidget {}

          Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.fg(0.08)
          }

          StatsWidget {}

          Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.fg(0.08)
          }

          CalPanel {}
        }
      }
    }
  }

  HyprlandFocusGrab {
    windows: [panel]
    active:  panel.open
    onCleared: panel.open = false
  }
}