pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// music bars from cava, only while something plays
Singleton {
  id: root
  readonly property int count: 6
  readonly property bool playing: (Mpris.players?.values ?? []).some(p => p.isPlaying)
  property var levels: []

  readonly property string conf: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-cava.conf"

  Process {
    running: root.playing
    command: ["sh", "-c", "printf '%s' \"$1\" > \"$0\" && exec cava -p \"$0\"", root.conf,
      "[general]\nbars = " + root.count + "\nframerate = 30\n[input]\nmethod = pipewire\n"
      + "[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nbar_delimiter = 59\nframe_delimiter = 10\n"]
    stdout: SplitParser {
      onRead: data => root.levels = data.split(";").filter(x => x !== "").map(x => +x / 100)
    }
    onRunningChanged: if (!running) root.levels = []
  }
}
