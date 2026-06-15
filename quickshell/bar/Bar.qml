import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "modules"

PanelWindow {
  id: bar

  required property var modelData
  screen: modelData
  visible: true

  anchors {
    top: true
    left: true
    right: true
  }

  implicitHeight: 28
  WlrLayershell.layer: WlrLayer.Top
  exclusiveZone: implicitHeight

  color: Theme.background

  Item {
    anchors.fill: parent

    // LEFT – status group
    StatusGroup {
      id: statusGroup
      anchors.left: parent.left
      anchors.leftMargin: 8
      anchors.verticalCenter: parent.verticalCenter

      Behavior on opacity {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
      }
    }

    Row {
      anchors.centerIn: parent
      spacing: 0

      ClockWidget {
        Behavior on implicitWidth {
          NumberAnimation { duration: 45; easing.type: Easing.OutCubic }
        }
      }

      WorkspacesWidget {
        Behavior on implicitWidth {
          NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
        }
      }

      CtlsGroup {
        Behavior on implicitWidth {
          NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
        }
      }
    }

    // RIGHT – tray
    TrayGroup {
      id: trayGroup
      anchors.right: parent.right
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter

      Behavior on implicitWidth {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
      }
    }
  }
}
