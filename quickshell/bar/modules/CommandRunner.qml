import Quickshell.Io
import QtQuick

Item {
  id: root

  property var queue: []
  property string currentCommand: ""
  property string stdoutText: ""
  property string stderrText: ""

  function run(command) {
    if (!command || command === "")
      return

    queue = queue.concat([command])
    drain()
  }

  function drain() {
    if (proc.running || queue.length === 0)
      return

    currentCommand = queue[0]
    queue = queue.slice(1)
    stdoutText = ""
    stderrText = ""

    proc.command = ["setsid", "-f", "bash", "-lc", currentCommand]
    proc.running = true
  }

  function failureText() {
    var text = stderrText.trim()
    if (text === "")
      text = stdoutText.trim()
    if (text === "")
      text = currentCommand

    return text.length > 220 ? text.substring(0, 217) + "..." : text
  }

  Process {
    id: proc

    stdout: SplitParser {
      onRead: function(data) { root.stdoutText += data + "\n" }
    }

    stderr: SplitParser {
      onRead: function(data) { root.stderrText += data + "\n" }
    }

    onExited: function(exitCode) {
      if (exitCode !== 0) {
        failProc.command = ["notify-send", "Bar command failed", root.failureText()]
        failProc.running = true
      }

      root.drain()
    }
  }

  Process {
    id: failProc
  }
}
