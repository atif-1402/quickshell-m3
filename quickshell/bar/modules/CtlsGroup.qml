import QtQuick
import ".."
import QtQuick.Layouts
import "."

// group/ctls: pulseaudio, bluetooth, network, battery
GroupBox {
  spacing: -1

  AudioWidget     {}
  BluetoothWidget {}
  NetworkWidget   {}
}
