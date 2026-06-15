import Quickshell
import QtQuick

ShellRoot {
  Variants {
    model: Quickshell.screens
    OsdWindow {}
  }
}
