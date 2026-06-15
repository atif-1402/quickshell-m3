import QtQuick
import QtQuick.Layouts
import "."

Item {
  id: root
  Layout.fillWidth: true
  implicitHeight: col.implicitHeight

  property string label:    ""
  property real   value:    0
  property string detail:   ""
  property color  barColor: Theme.foreground

  ColumnLayout {
    id: col
    anchors { left: parent.left; right: parent.right }
    spacing: 4

    RowLayout {
      Layout.fillWidth: true
      Text {
        text: root.label
        color: Theme.fg(0.5)
        font.family: Theme.fontFamily
        font.pixelSize: 11
        Layout.preferredWidth: 40
      }
      Item { Layout.fillWidth: true }
      Text {
        text: root.detail
        color: Theme.fg(0.6)
        font.family: Theme.fontFamily
        font.pixelSize: 11
      }
    }

    Rectangle {
      Layout.fillWidth: true
      height: 4
      radius: 2
      color: Theme.fg(0.10)

      Rectangle {
        width:  Math.max(radius * 2, parent.width * root.value / 100)
        height: parent.height
        radius: 2
        color:  root.barColor
        Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation  { duration: 400 } }
      }
    }
  }
}