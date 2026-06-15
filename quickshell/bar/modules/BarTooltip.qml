import QtQuick
import Quickshell
import ".."

PopupWindow {
  id: tip

  required property Item target
  property string tooltipText: ""
  property bool hovered: false

  property bool shown: hovered && tooltipText !== "" && targetWindow

  readonly property real gap: 4
  readonly property var targetWindow: target && target.QsWindow.window ? target.QsWindow.window : null

  visible: targetWindow && tooltipText !== "" && (shown || hideAnim.running)

  anchor.window: targetWindow
  anchor.rect: Qt.rect(
    target && targetWindow ? target.mapToItem(targetWindow.contentItem, target.width / 2, 0).x - implicitWidth / 2 : 0,
    target && targetWindow ? target.mapToItem(targetWindow.contentItem, 0, target.height).y + gap : 0,
    0,
    0
  )

  implicitWidth: measureLabel.implicitWidth + 24
  implicitHeight: measureLabel.implicitHeight + 16
  color: "transparent"

  onShownChanged: {
    if (shown)
      showAnim.restart()
    else
      hideAnim.restart()
  }

  Item {
    id: body
    anchors.fill: parent
    opacity: 0
    scale: 0.86
    y: -10
    transformOrigin: Item.Top

    Rectangle {
      anchors.fill: parent
      color: Theme.tooltipBg
      radius: 8
      border.color: Theme.tooltipBorder
      border.width: 1
    }

    Text {
      anchors.centerIn: parent
      text: tip.tooltipText
      color: Theme.foreground
      font.family: Theme.fontFamily
      font.pixelSize: 13
    }
  }

  SequentialAnimation {
    id: showAnim

    ScriptAction {
      script: {
        hideAnim.stop()
        body.opacity = 1
        body.y = -10
        body.scale = 0.86
      }
    }

    ParallelAnimation {
      NumberAnimation { target: body; property: "y"; to: 2; duration: 130; easing.type: Easing.OutBack; easing.overshoot: 1.7 }
      NumberAnimation { target: body; property: "scale"; to: 1.04; duration: 130; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
      NumberAnimation { target: body; property: "opacity"; to: 1; duration: 45; easing.type: Easing.OutCubic }
    }

    ParallelAnimation {
      NumberAnimation { target: body; property: "y"; to: 0; duration: 90; easing.type: Easing.OutCubic }
      NumberAnimation { target: body; property: "scale"; to: 1; duration: 90; easing.type: Easing.OutCubic }
    }
  }

  ParallelAnimation {
    id: hideAnim

    NumberAnimation { target: body; property: "y"; to: -6; duration: 95; easing.type: Easing.InCubic }
    NumberAnimation { target: body; property: "scale"; to: 0.92; duration: 95; easing.type: Easing.InCubic }
    NumberAnimation { target: body; property: "opacity"; to: 0; duration: 80; easing.type: Easing.InCubic }
  }

  Text {
    id: measureLabel
    visible: false
    text: tip.tooltipText
    font.family: Theme.fontFamily
    font.pixelSize: 13
  }
}
