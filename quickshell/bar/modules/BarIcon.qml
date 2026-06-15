import QtQuick
import ".."

// Generic icon button used by battery, pulseaudio, network, bluetooth, etc.
// min-width: 11px; margin: 0 4px; icon + optional tooltip
Item {
  id: root

  property string icon:       ""
  property string tooltipText: ""
  property int    iconSize:   12
  property color  iconColor:  Theme.foreground
  property bool   active:     false   // for indicator .active class
  property string activeColor: Theme.foreground
  property string clickCommand: ""
  property string rightClickCommand: ""

  signal clicked()
  signal rightClicked()

  implicitWidth:  Math.max(11, lbl.implicitWidth) + 8   // 4px each side
  implicitHeight: 28
  width: implicitWidth
  height: implicitHeight

  CommandRunner {
    id: runner
  }

  Text {
    id: lbl
    anchors.centerIn: parent
    text: root.icon
    color: root.active ? root.activeColor : root.iconColor
    font.family: "Material Symbols Rounded"
    font.pixelSize: root.iconSize

    opacity: mouse.containsMouse ? 0.8 : 1.0
    Behavior on opacity { NumberAnimation { duration: 150 } }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onClicked: function(event) {
      if (event.button === Qt.LeftButton) {
        if (root.clickCommand !== "")
          runner.run(root.clickCommand)
        root.clicked()
      } else if (event.button === Qt.RightButton) {
        if (root.rightClickCommand !== "")
          runner.run(root.rightClickCommand)
        root.rightClicked()
      }
    }
  }

  BarTooltip {
    target: root
    hovered: mouse.containsMouse
    tooltipText: root.tooltipText
  }
}
