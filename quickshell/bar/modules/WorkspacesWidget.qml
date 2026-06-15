import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import ".."
import QtQuick.Layouts

Item {
  id: root

  implicitHeight: 28
  implicitWidth: row.implicitWidth + 18

  property var persistentIds: [1, 2, 3, 4, 5]
  property var occupiedIds: ({})

property var allIds: {
    var ids = persistentIds.slice()

    // persist any occupied workspace beyond 5
    for (var id in root.occupiedIds) {
      var n = parseInt(id)
      if (n > 0 && ids.indexOf(n) === -1) ids.push(n)
    }

    // always include active workspace
    if (Hyprland.focusedWorkspace !== null) {
      var fid = Hyprland.focusedWorkspace.id
      if (fid > 0 && ids.indexOf(fid) === -1) ids.push(fid)
    }

    // fill gaps up to max
    if (ids.length > 0) {
      var max = Math.max.apply(null, ids)
      for (var j = 1; j <= max; j++) {
        if (ids.indexOf(j) === -1) ids.push(j)
      }
    }

    ids.sort(function(a, b) { return a - b })
    return ids
  }

  Process {
    id: clientsProc
    command: ["hyprctl", "clients", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var clients = JSON.parse(this.text)
          var occupied = {}
          for (var i = 0; i < clients.length; i++) {
            var wsId = clients[i].workspace.id
            if (wsId > 0) occupied[wsId] = true
          }
          root.occupiedIds = occupied
        } catch(e) {}
      }
    }
  }

  function refresh() {
    clientsProc.running = true
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var n = event.name
      if (n === "openwindow"        || n === "closewindow"       ||
          n === "movewindowv2"      || n === "createworkspacev2" ||
          n === "destroyworkspacev2"|| n === "workspacev2") {
        root.refresh()
      }
    }
  }

  Component.onCompleted: root.refresh()

  RowLayout {
    id: row
    anchors.centerIn: parent
    spacing: 2

    Repeater {
      model: root.allIds

      delegate: Rectangle {
        id: pill

        required property int modelData
        required property int index

        property bool isEmpty:  !root.occupiedIds[modelData]
        property bool isActive: Hyprland.focusedWorkspace !== null &&
                                Hyprland.focusedWorkspace.id === modelData
        property bool isFirst:  index === 0
        property bool isLast:   index === root.allIds.length - 1

        height:              22
        width:               20
        Layout.topMargin:    3
        Layout.bottomMargin: 3

        topLeftRadius:     isActive ? 9 : hov.hovered ? 7 : isFirst ? 8 : 6
        topRightRadius:    isActive ? 9 : hov.hovered ? 7 : isLast  ? 8 : 6
        bottomRightRadius: isActive ? 9 : hov.hovered ? 7 : isLast  ? 8 : 6
        bottomLeftRadius:  isActive ? 9 : hov.hovered ? 7 : isFirst ? 8 : 6

        color: isActive    ? Theme.wsPillActive
             : hov.hovered ? Theme.wsPillHover
             : Theme.wsPill

        opacity: isEmpty ? (isActive ? 1 : 0.5) : 1.0

        Behavior on color   { ColorAnimation  { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on topLeftRadius     { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on topRightRadius    { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on bottomLeftRadius  { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on bottomRightRadius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Text {
          anchors.centerIn: parent
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: String(modelData)
          color: Theme.wsPillFg
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSize
          font.weight: Theme.fontWeight
        }

        HoverHandler { id: hov }

        TapHandler {
          onTapped: Hyprland.dispatch("workspace " + pill.modelData)
        }
      }
    }
  }
}