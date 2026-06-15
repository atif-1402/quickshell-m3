import QtQuick
import ".."
import QtQuick.Layouts
import "."

// group/status: weather, screen-recording, idle, notification-silencing, voxtype, update
GroupBox {
  spacing: 2.5

  BatteryWidget             {}
  Dot                       {}
  MediaWidget               {}
}
