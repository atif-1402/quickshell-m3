import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import ".."
import "."

GroupBox {
  spacing: 8

  // ── style config ─────────────────────────────────────────────
  readonly property int   menuWidth:    120
  readonly property int   itemHeight:   26
  readonly property int   menuRadius:   12
  readonly property int   fontSize:     11
  readonly property real  hoverAlpha:   0.08
  readonly property real  sepAlpha:     0.06

  Repeater {
    model: SystemTray.items

    delegate: Item {
      id: delegate
      required property SystemTrayItem modelData
      implicitWidth:  13
      implicitHeight: 13
      Layout.alignment: Qt.AlignVCenter

      property bool menuOpen: false
      property string iconSource: {
        var icon = String(delegate.modelData.icon || "")
        if (icon === "")
          return ""
        if (icon.startsWith("image://") || icon.startsWith("file:") || icon.startsWith("/") || icon.indexOf("://") !== -1)
          return icon

        return Quickshell.iconPath(icon, true)
      }

      Image {
        id: trayIcon
        anchors.fill: parent
        source: delegate.iconSource
        sourceSize.width: 18
        sourceSize.height: 18
        fillMode: Image.PreserveAspectFit
        smooth: true
        opacity: hov.hovered ? 0.7 : 1.0
        scale: 1
        Behavior on opacity { NumberAnimation { duration: 150 } }
      }

      HoverHandler { id: hov }

      TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: {
          iconClickAnim.restart()
          delegate.modelData.activate()
        }
      }

      TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: {
          iconClickAnim.restart()
          delegate.menuOpen = !delegate.menuOpen
        }
      }

      SequentialAnimation {
        id: iconClickAnim

        NumberAnimation {
          target: trayIcon
          property: "scale"
          to: 0.78
          duration: 70
          easing.type: Easing.OutCubic
        }

        NumberAnimation {
          target: trayIcon
          property: "scale"
          to: 1.12
          duration: 105
          easing.type: Easing.OutBack
          easing.overshoot: 1.8
        }

        NumberAnimation {
          target: trayIcon
          property: "scale"
          to: 1
          duration: 75
          easing.type: Easing.OutCubic
        }
      }

      QsMenuOpener {
        id: opener
        menu: delegate.modelData.menu
      }

      PopupWindow {
        id: menuPopup
        visible: delegate.menuOpen || hideMenuAnim.running
        anchor.window: delegate.QsWindow.window
        anchor.rect: Qt.rect(
          delegate.mapToItem(null, 0, 0).x + delegate.width - menuWidth,
          delegate.QsWindow.window.height + 4,
          0, 0
        )

        implicitWidth:  menuWidth
        implicitHeight: menuCol.implicitHeight + 12

        color: "transparent"

        onVisibleChanged: {
          if (!visible) {
            menuBody.opacity = 0
            menuBody.y = -10
            menuBody.scale = 0.9
          }
        }

        Connections {
          target: delegate

          function onMenuOpenChanged() {
            if (delegate.menuOpen)
              showMenuAnim.restart()
            else
              hideMenuAnim.restart()
          }
        }

        HyprlandFocusGrab {
          windows: [menuPopup]
          active: delegate.menuOpen
          onCleared: delegate.menuOpen = false
        }

        Rectangle {
          id: menuBody
          anchors.fill: parent
          opacity: 0
          scale: 0.9
          y: -10
          transformOrigin: Item.TopRight
          color:             Theme.background
          topLeftRadius:     menuRadius
          topRightRadius:    menuRadius
          bottomLeftRadius:  menuRadius
          bottomRightRadius: menuRadius
          border.color: Theme.fg(sepAlpha)
          border.width: 1
          clip: true

          Column {
            id: menuCol
            anchors {
              top:    parent.top
              left:   parent.left
              right:  parent.right
              margins: 6
            }
            spacing: 1

            Repeater {
              model: opener.children

              delegate: Item {
                id: menuItem
                required property QsMenuEntry modelData
                width:  menuCol.width
                height: modelData.isSeparator ? 9 : itemHeight

                // ── separator ──────────────────────────────
                Rectangle {
                  visible:          menuItem.modelData.isSeparator
                  anchors.centerIn: parent
                  width:            parent.width - 8
                  height:           1
                  color:            Theme.fg(sepAlpha)
                }

                // ── normal item ────────────────────────────
                Rectangle {
                  visible:      !menuItem.modelData.isSeparator
                  anchors.fill: parent
                  radius:       6
                  color:        itemHov.hovered && menuItem.modelData.enabled
                                  ? Theme.fg(hoverAlpha) : "transparent"
                  Behavior on color { ColorAnimation { duration: 100 } }

                  RowLayout {
                    anchors {
                      left:           parent.left
                      right:          parent.right
                      verticalCenter: parent.verticalCenter
                      leftMargin:     10
                      rightMargin:    8
                    }
                    spacing: 4

                    Text {
                      text:             menuItem.modelData.text
                      color:            menuItem.modelData.enabled
                                          ? Theme.foreground : Theme.fg(0.35)
                      font.family:      Theme.fontFamily
                      font.pixelSize:   fontSize
                      elide:            Text.ElideRight
                      Layout.fillWidth: true
                    }

                    Text {
                      visible:        menuItem.modelData.hasChildren
                      text:           ""
                      font.family:    "JetBrainsMono Nerd Font Propo"
                      font.pixelSize: 9
                      color:          Theme.fg(0.4)
                    }
                  }

                  HoverHandler { id: itemHov }

                  // use native QsMenuAnchor for submenus
                  QsMenuAnchor {
                    id: subAnchor
                    anchor.window: menuPopup
                    menu: menuItem.modelData.hasChildren ? menuItem.modelData : null
                  }

                  TapHandler {
                    enabled: menuItem.modelData.enabled && !menuItem.modelData.isSeparator
                    onTapped: {
                      if (menuItem.modelData.hasChildren) {
                        subAnchor.open()
                      } else {
                        menuItem.modelData.triggered()
                        delegate.menuOpen = false
                      }
                    }
                  }
                }
              }
            }
          }
        }

        SequentialAnimation {
          id: showMenuAnim

          ScriptAction {
            script: {
              hideMenuAnim.stop()
              menuBody.opacity = 1
              menuBody.y = -10
              menuBody.scale = 0.9
            }
          }

          ParallelAnimation {
            NumberAnimation { target: menuBody; property: "y"; to: 2; duration: 140; easing.type: Easing.OutBack; easing.overshoot: 1.7 }
            NumberAnimation { target: menuBody; property: "scale"; to: 1.035; duration: 140; easing.type: Easing.OutBack; easing.overshoot: 1.35 }
            NumberAnimation { target: menuBody; property: "opacity"; to: 1; duration: 55; easing.type: Easing.OutCubic }
          }

          ParallelAnimation {
            NumberAnimation { target: menuBody; property: "y"; to: 0; duration: 95; easing.type: Easing.OutCubic }
            NumberAnimation { target: menuBody; property: "scale"; to: 1; duration: 95; easing.type: Easing.OutCubic }
          }
        }

        ParallelAnimation {
          id: hideMenuAnim

          NumberAnimation { target: menuBody; property: "y"; to: -7; duration: 100; easing.type: Easing.InCubic }
          NumberAnimation { target: menuBody; property: "scale"; to: 0.94; duration: 100; easing.type: Easing.InCubic }
          NumberAnimation { target: menuBody; property: "opacity"; to: 0; duration: 85; easing.type: Easing.InCubic }
        }
      }
    }
  }

  RowLayout {
    spacing: 2.5
    Layout.alignment: Qt.AlignVCenter

    ScreenRecordingWidget     {}
    IdleWidget                {}
    NotificationSilenceWidget {}
    VoxtypeWidget             {}
    WeatherWidget             {}
    UpdateWidget              {}
  }
}
