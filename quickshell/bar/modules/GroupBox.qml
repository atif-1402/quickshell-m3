import QtQuick
import ".."
import QtQuick.Layouts

// Replicates the shared CSS for #group-status, #group-ctls, #group-trayx:
//   margin: 2px top/3px bottom, padding: 0 4px + 5px right
//   on-hover: bg alpha(@foreground,0.1) border-radius 24px
Item {
  id: root

  default property alias content: inner.data
  property alias spacing: inner.spacing

  implicitWidth:  inner.implicitWidth + 9
  implicitHeight: 28

  property bool hovered: hov.hovered

  Rectangle {
    anchors.fill: parent
    anchors.topMargin:    2
    anchors.bottomMargin: 2
    radius: 24
    color: root.hovered ? Theme.groupHover : "transparent"
    Behavior on color { ColorAnimation { duration: 150 } }
  }

  RowLayout {
    id: inner
    anchors {
      left:           parent.left
      right:          parent.right
      verticalCenter: parent.verticalCenter
      leftMargin:     4
      rightMargin:    5
    }
    spacing: 0
  }

  HoverHandler { id: hov }
}
