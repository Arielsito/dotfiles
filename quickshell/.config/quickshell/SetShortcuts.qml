import QtQuick
import Quickshell
import Quickshell.Io

// shortcuts: niri's binds.kdl and local.kdl, grouped by their comments; only to look at
Column {
  id: root
  width: parent?.width ?? 0
  spacing: 14
  property var main: []
  property var local: []
  // local.kdl comes last in niri, so its keys win
  readonly property var groups: {
    const ids = local.reduce((a, g) => a.concat(g.binds.map(b => b.id)), []);
    return main.map(g => ({ name: g.name, binds: g.binds.filter(b => !ids.includes(b.id)) }))
      .filter(g => g.binds.length).concat(local);
  }

  // media keys: short names for the key and what it does
  readonly property var media: ({
    AudioRaiseVolume: ["Vol +", "Volume up"],
    AudioLowerVolume: ["Vol −", "Volume down"],
    AudioMute: ["Mute", "Mute"],
    AudioMicMute: ["Mic", "Mute the microphone"],
    MonBrightnessUp: ["Bright +", "Brightness up"],
    MonBrightnessDown: ["Bright −", "Brightness down"],
    AudioPlay: ["Play", "Play / pause"],
    AudioStop: ["Stop", "Stop"],
    AudioPrev: ["Prev", "Previous track"],
    AudioNext: ["Next", "Next track"]
  })
  function action(props, body) {
    const t = props.match(/hotkey-overlay-title="([^"]*)"/);
    if (t)
      return t[1];
    const ipc = body.match(/^spawn "qs" "ipc" "call" "([^"]+)"/);
    if (ipc)
      return ipc[1][0].toUpperCase() + ipc[1].slice(1);
    const sh = body.match(/^spawn(?:-sh)? (.*)$/);
    if (sh)
      return sh[1].replace(/"/g, "").replace(/\s+/g, " ");
    // niri action: its name in words, then its arguments
    const m = body.match(/^(\S+)\s*(.*)$/);
    if (!m)
      return body;
    const name = m[1].replace(/-/g, " ");
    return name[0].toUpperCase() + name.slice(1) + (m[2] ? " " + m[2].replace(/"/g, "") : "");
  }
  // only the lines inside binds { }
  function bindLines(text) {
    const out = [];
    let depth = 0, inside = false;
    for (const l of text.split("\n").map(l => l.trim())) {
      if (depth === 0 && /^binds\s*\{\s*$/.test(l)) {
        inside = true;
        depth = 1;
        continue;
      }
      if (!l.startsWith("//"))
        depth = Math.max(0, depth + (l.match(/\{/g) ?? []).length - (l.match(/\}/g) ?? []).length);
      if (inside && depth <= 0) {
        inside = false;
        depth = 0;
        continue;
      }
      if (inside)
        out.push(l);
    }
    return out;
  }
  function parse(text, first) {
    const out = [];
    let cur = { name: first, binds: [] };
    const lines = bindLines(text);
    for (let n = 0; n < lines.length; n++) {
      const l = lines[n];
      const c = l.match(/^\/\/\s*([^{]*)$/);
      // a heading: one short comment line after a blank one, right above a bind; notes are skipped
      const prev = n > 0 ? lines[n - 1] : "";
      const next = lines[n + 1] ?? "";
      if (c && (c[1].trim().endsWith(".") || !(prev === "" || prev.endsWith("{")) || next === "" || next.startsWith("//")))
        continue;
      if (c) {
        if (cur.binds.length)
          out.push(cur);
        const t = c[1].trim();
        if (!t)
          continue;
        cur = { name: t[0].toUpperCase() + t.slice(1), binds: [] };
        continue;
      }
      const b = l.match(/^([^\s{\/][^\s{]*)((?:\s+[a-z-]+=(?:"[^"]*"|\S+))*)\s*\{\s*(.*?);?\s*\}$/);
      if (b) {
        const keys = b[1].split("+").map(k => media[k.replace(/^XF86/, "")] ? media[k.replace(/^XF86/, "")][0] : k.replace(/^XF86/, ""));
        const key = b[1].replace(/^XF86/, "");
        const title = b[2].match(/hotkey-overlay-title="([^"]*)"/);
        cur.binds.push({ id: b[1], keys: keys, what: !title && media[key] ? media[key][1] : action(b[2], b[3]) });
      }
    }
    if (cur.binds.length)
      out.push(cur);
    return out;
  }
  FileView {
    path: Quickshell.env("HOME") + "/.config/niri/binds.kdl"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.main = root.parse(text(), "General")
    onLoadFailed: root.main = []
  }
  FileView {
    path: Quickshell.env("HOME") + "/.config/niri/local.kdl"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.local = root.parse(text(), "This machine")
    onLoadFailed: root.local = []
  }

  Repeater {
    model: root.groups
    SettingCard {
      id: group
      required property var modelData
      Text {
        x: 18
        height: 40
        verticalAlignment: Text.AlignBottom
        bottomPadding: 10
        width: parent.width - 36
        elide: Text.ElideRight
        text: group.modelData.name
        color: Theme.ui.muted
        font.family: Theme.font
        font.pixelSize: Theme.fontLabel
        font.weight: Font.DemiBold
      }
      Repeater {
        model: group.modelData.binds
        Item {
          id: bind
          required property var modelData
          width: parent.width
          height: 40
          Rectangle { x: 18; width: parent.width - 36; height: 1; color: Theme.ui.dim }
          // key chips
          Row {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Repeater {
              model: bind.modelData.keys
              Rectangle {
                required property string modelData
                width: Math.max(24, keyText.implicitWidth + 14)
                height: 24
                radius: 8
                color: "transparent"
                border.width: 1
                border.color: Theme.ui.dim
                Text {
                  id: keyText
                  anchors.centerIn: parent
                  text: parent.modelData
                  color: Theme.ui.fg
                  font.family: Theme.font
                  font.pixelSize: Theme.fontSmall
                  font.weight: Font.Medium
                }
              }
            }
          }
          Text {
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * 0.55
            horizontalAlignment: Text.AlignRight
            text: bind.modelData.what
            color: Theme.ui.muted
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fontLabel
          }
        }
      }
      // closes the card's padding
      Item { width: 1; height: 8 }
    }
  }
}
