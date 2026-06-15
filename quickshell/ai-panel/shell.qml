import qs.services
import qs.modules.common
import "modules/ii/sidebarLeft"
 
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root

    Component.onCompleted: {
        GlobalStates.sidebarLeftOpen = true
    }

    // File-based toggle (touch /tmp/ai-panel-toggle to toggle)
    property var _toggleProc: Process {
        command: ["bash", "-c", "test -f /tmp/ai-panel-toggle && rm -f /tmp/ai-panel-toggle && echo yes"]
        property string _out: ""
        stdout: SplitParser {
            onRead: function(line) { _toggleProc._out = line.trim() }
        }
        onExited: {
            if (_toggleProc._out === "yes")
                GlobalStates.sidebarLeftOpen = !GlobalStates.sidebarLeftOpen
            _toggleProc._out = ""
        }
    }
    Timer {
        interval: 250; running: true; repeat: true
        onTriggered: { if (!_toggleProc.running) _toggleProc.running = true }
    }

    SidebarLeft {
        id: sidebarLeftItem
    }
}
