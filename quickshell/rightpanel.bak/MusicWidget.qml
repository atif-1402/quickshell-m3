import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import "."

Item {
  id: root
  Layout.fillWidth: true
  implicitHeight: playerCol.implicitHeight

  property MprisPlayer player: {
    for (var i = 0; i < Mpris.players.count; i++) {
      if (Mpris.players.values[i].playbackState === MprisPlaybackState.Playing)
        return Mpris.players.values[i]
    }
    return Mpris.players.count > 0 ? Mpris.players.values[0] : null
  }

  property bool hasPlayer: player !== null

  function formatTime(secs) {
    var s = Math.floor(secs)
    var m = Math.floor(s / 60)
    s = s % 60
    return m + ":" + (s < 10 ? "0" + s : s)
  }

  ColumnLayout {
    id: playerCol
    anchors { left: parent.left; right: parent.right }
    spacing: 10

    Text {
      text: "Now Playing"
      color: Theme.fg(0.5)
      font.family: Theme.fontFamily
      font.pixelSize: 10
      font.weight: Font.Medium
    }

    Text {
      visible: !root.hasPlayer
      text: "Nothing playing"
      color: Theme.fg(0.3)
      font.family: Theme.fontFamily
      font.pixelSize: 12
    }

    ColumnLayout {
      visible: root.hasPlayer
      Layout.fillWidth: true
      spacing: 8

      RowLayout {
        Layout.fillWidth: true
        spacing: 12

        // album art
        Rectangle {
          width: 56; height: 56
          radius: 8
          color: Theme.fg(0.08)
          clip: true

          Image {
            anchors.fill: parent
            source: root.hasPlayer ? (root.player.trackArtUrl || "") : ""
            fillMode: Image.PreserveAspectCrop
            smooth: true
          }

          Text {
            visible: !root.hasPlayer || root.player.trackArtUrl === ""
            anchors.centerIn: parent
            text: "󰎆"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 24
            color: Theme.fg(0.3)
          }
        }

        // track info
        ColumnLayout {
          Layout.fillWidth: true
          spacing: 3

          Text {
            text: root.hasPlayer ? (root.player.trackTitle || "Unknown") : ""
            color: Theme.foreground
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.Medium
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: root.hasPlayer ? (root.player.trackArtist || "") : ""
            color: Theme.fg(0.6)
            font.family: Theme.fontFamily
            font.pixelSize: 11
            elide: Text.ElideRight
            Layout.fillWidth: true
          }

          Text {
            text: root.hasPlayer ? (root.player.trackAlbum || "") : ""
            color: Theme.fg(0.4)
            font.family: Theme.fontFamily
            font.pixelSize: 10
            elide: Text.ElideRight
            Layout.fillWidth: true
          }
        }
      }

      // progress bar
      Item {
        Layout.fillWidth: true
        height: 4
        visible: root.hasPlayer && root.player.length > 0

        Rectangle {
          anchors.fill: parent
          radius: 2
          color: Theme.fg(0.12)
        }

        Rectangle {
          width: root.hasPlayer && root.player.length > 0
                   ? parent.width * (root.player.position / root.player.length) : 0
          height: parent.height
          radius: 2
          color: Theme.foreground
          Behavior on width { NumberAnimation { duration: 1000 } }
        }
      }

      // time
      RowLayout {
        Layout.fillWidth: true
        visible: root.hasPlayer && root.player.length > 0

        Text {
          text: root.hasPlayer ? formatTime(root.player.position) : "0:00"
          color: Theme.fg(0.4)
          font.family: Theme.fontFamily
          font.pixelSize: 10
        }
        Item { Layout.fillWidth: true }
        Text {
          text: root.hasPlayer ? formatTime(root.player.length) : "0:00"
          color: Theme.fg(0.4)
          font.family: Theme.fontFamily
          font.pixelSize: 10
        }
      }

      // controls
      RowLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignHCenter
        spacing: 16

        Text {
          text: "󰒮"
          font.family: "JetBrainsMono Nerd Font Propo"
          font.pixelSize: 18
          color: prevHov.hovered ? Theme.foreground : Theme.fg(0.5)
          Behavior on color { ColorAnimation { duration: 100 } }
          HoverHandler { id: prevHov }
          TapHandler { onTapped: if (root.hasPlayer) root.player.previous() }
        }

        Rectangle {
          width: 36; height: 36; radius: 18
          color: playHov.hovered ? Theme.fg(0.15) : Theme.fg(0.10)
          Behavior on color { ColorAnimation { duration: 100 } }
          Text {
            anchors.centerIn: parent
            text: root.hasPlayer && root.player.playbackState === MprisPlaybackState.Playing
                    ? "󰏤" : "󰐊"
            font.family: "JetBrainsMono Nerd Font Propo"
            font.pixelSize: 16
            color: Theme.foreground
          }
          HoverHandler { id: playHov }
          TapHandler { onTapped: if (root.hasPlayer) root.player.togglePlaying() }
        }

        Text {
          text: "󰒭"
          font.family: "JetBrainsMono Nerd Font Propo"
          font.pixelSize: 18
          color: nextHov.hovered ? Theme.foreground : Theme.fg(0.5)
          Behavior on color { ColorAnimation { duration: 100 } }
          HoverHandler { id: nextHov }
          TapHandler { onTapped: if (root.hasPlayer) root.player.next() }
        }
      }
    }
  }
}