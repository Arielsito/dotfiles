pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// music bars from cava, only while something plays
Singleton {
  id: root
  readonly property int count: 6
  readonly property var player: (Mpris.players?.values ?? []).find(p => p.isPlaying) ?? null
  readonly property bool playing: !!player
  readonly property string art: player?.trackArtUrl ?? ""
  property var levels: []

  // cover tint, lifted so it reads on the dark pill
  readonly property color tint: {
    let best = null, score = -1;
    for (const c of quant.colors) {
      const s = c.hsvSaturation * c.hsvValue;
      if (s > score) {
        score = s;
        best = c;
      }
    }
    return best ? Qt.hsla(best.hslHue, Math.max(best.hslSaturation, 0.35), Math.max(best.hslLightness, 0.65), 1) : Theme.accent;
  }
  ColorQuantizer {
    id: quant
    source: root.art
    depth: 3
    rescaleSize: 32
  }

  readonly property string conf: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-cava.conf"

  Process {
    running: root.playing
    command: ["sh", "-c", "printf '%s' \"$1\" > \"$0\" && exec cava -p \"$0\"", root.conf,
      "[general]\nbars = " + root.count + "\nframerate = 30\n[input]\nmethod = pipewire\n"
      + "[output]\nmethod = raw\nraw_target = /dev/stdout\ndata_format = ascii\nascii_max_range = 100\nbar_delimiter = 59\nframe_delimiter = 10\n"
      + "[smoothing]\nnoise_reduction = 88\nmonstercat = 1\n"]
    stdout: SplitParser {
      onRead: data => root.levels = data.split(";").filter(x => x !== "").map(x => +x / 100)
    }
    onRunningChanged: if (!running) root.levels = []
  }
}
