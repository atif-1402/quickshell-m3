import QtQuick
import QtQuick.Layouts
import "."

Item {
  id: root
  Layout.fillWidth: true
  implicitHeight: col.implicitHeight

  property date now:          new Date()
  property int  displayYear:  now.getFullYear()
  property int  displayMonth: now.getMonth()

  readonly property var monthNames: [
    "January","February","March","April","May","June",
    "July","August","September","October","November","December"
  ]

  Timer {
    interval: 60000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.now = new Date()
  }

  function firstDow(y, m)    { return new Date(y, m, 1).getDay() }
  function daysInMonth(y, m) { return new Date(y, m + 1, 0).getDate() }

  property var cells: {
    var arr   = []
    var fd    = firstDow(displayYear, displayMonth)
    var dim   = daysInMonth(displayYear, displayMonth)
    var today = now.getDate()
    for (var i = 0; i < fd; i++)
      arr.push({ day: 0, isToday: false, empty: true })
    for (var d = 1; d <= dim; d++)
      arr.push({ day: d, isToday: (d === today && displayMonth === now.getMonth() && displayYear === now.getFullYear()), empty: false })
    return arr
  }

  ColumnLayout {
    id: col
    anchors { left: parent.left; right: parent.right }
    spacing: 8

    RowLayout {
      Layout.fillWidth: true

      Text {
        text: "Calendar"
        color: Theme.fg(0.5)
        font.family: Theme.fontFamily
        font.pixelSize: 10
        font.weight: Font.Medium
      }

      Item { Layout.fillWidth: true }

      Text {
        text: ""
        font.family: "JetBrainsMono Nerd Font Propo"
        font.pixelSize: 12
        color: prevHov.hovered ? Theme.foreground : Theme.fg(0.4)
        Behavior on color { ColorAnimation { duration: 100 } }
        HoverHandler { id: prevHov }
        TapHandler {
          onTapped: {
            if (root.displayMonth === 0) { root.displayMonth = 11; root.displayYear-- }
            else root.displayMonth--
          }
        }
      }

      Text {
        text: root.monthNames[root.displayMonth] + " " + root.displayYear
        color: Theme.foreground
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
        leftPadding: 6
        rightPadding: 6
      }

      Text {
        text: ""
        font.family: "JetBrainsMono Nerd Font Propo"
        font.pixelSize: 12
        color: nextHov.hovered ? Theme.foreground : Theme.fg(0.4)
        Behavior on color { ColorAnimation { duration: 100 } }
        HoverHandler { id: nextHov }
        TapHandler {
          onTapped: {
            if (root.displayMonth === 11) { root.displayMonth = 0; root.displayYear++ }
            else root.displayMonth++
          }
        }
      }
    }

    Grid {
      columns: 7
      Layout.fillWidth: true

      Repeater {
        model: ["Su","Mo","Tu","We","Th","Fr","Sa"]
        Text {
          required property string modelData
          width: col.width / 7
          text: modelData
          color: Theme.fg(0.4)
          font.family: Theme.fontFamily
          font.pixelSize: 10
          horizontalAlignment: Text.AlignHCenter
        }
      }
    }

    Grid {
      columns: 7
      Layout.fillWidth: true
      rowSpacing: 2

      Repeater {
        model: root.cells
        Rectangle {
          required property var modelData
          width:  col.width / 7
          height: 24
          radius: 6
          color:  modelData.isToday ? Theme.fg(0.15) : "transparent"
          Text {
            anchors.centerIn: parent
            text:        modelData.empty ? "" : String(modelData.day)
            color:       modelData.isToday ? Theme.foreground : Theme.fg(0.7)
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.weight: modelData.isToday ? Font.Bold : Font.Normal
          }
        }
      }
    }
  }
}