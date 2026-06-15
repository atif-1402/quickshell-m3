//@ pragma UseQApplication
import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

ShellRoot {
  Variants {
    model: Quickshell.screens
    Bar {}
  }
}
