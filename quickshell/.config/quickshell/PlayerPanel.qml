import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Shapes
import Quickshell.Widgets
import Quickshell.Services.Mpris

// now playing: art, title, bars | progress | controls
Item {
  id: root
  readonly property int pad: 22
  readonly property int art: 64
  implicitWidth: 400
  implicitHeight: 2 * pad + art + 18 + 20 + 14 + 40

  readonly property var player: {
    const ps = Mpris.players?.values ?? [];
    return ps.find(p => p.isPlaying) ?? ps[0] ?? null;
  }
  readonly property bool live: !!player
  readonly property bool playing: live && player.isPlaying
  readonly property real length: live && player.lengthSupported ? player.length : 0
  readonly property real position: live && player.positionSupported ? player.position : 0

  function prev() {
    const p = player;
    if (!p)
      return;
    if (p.canSeek && p.position > 3)
      p.position = 0;
    else
      p.previous();
  }
  function time(s) {
    s = Math.max(0, Math.floor(s));
    return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
  }

  focus: true
  Keys.onEscapePressed: Shell.close("player")
  Keys.onSpacePressed: player?.togglePlaying()
  Keys.onLeftPressed: prev()
  Keys.onRightPressed: player?.next()
  Keys.onPressed: e => {
    if (e.key === Qt.Key_N) {
      player?.next();
      e.accepted = true;
    } else if (e.key === Qt.Key_P) {
      prev();
      e.accepted = true;
    }
  }

  // the quantizer reads local files only: remote art is fetched first
  readonly property string artUrl: player?.trackArtUrl ?? ""
  property string artFile: ""
  function artPath(url) { return (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-art-" + Qt.md5(url); }
  function loadArt() {
    // between tracks the url is empty: keep the last color
    if (!artUrl)
      return;
    if (!artUrl.startsWith("http"))
      artFile = artUrl;
    else if (!fetch.running) {
      fetch.url = artUrl;
      fetch.running = true;
    }
  }
  onArtUrlChanged: loadArt()
  Component.onCompleted: loadArt()
  Process {
    id: fetch
    property string url
    // cached or written whole (one bar per screen); shortcut: never pruned, prune if /tmp grows
    command: ["sh", "-c", '[ -s "$1" ] || { curl -sfLo "$1.$$" "$2" && mv -f "$1.$$" "$1"; }', "sh", root.artPath(url), url]
    onExited: code => {
      // the track changed meanwhile: fetch the current one
      if (url !== root.artUrl)
        Qt.callLater(root.loadArt);
      else if (code === 0)
        root.artFile = "file://" + root.artPath(url);
    }
  }

  // mpris doesn't push the position
  Timer {
    running: root.visible && root.playing
    interval: 1000
    repeat: true
    onTriggered: root.player?.positionChanged()
  }
  onVisibleChanged: if (visible) player?.positionChanged()

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
    elide: Text.ElideRight
  }

  component Button: Rectangle {
    id: btn
    property string icon
    property real size: 1
    signal clicked()
    width: 40; height: 40; radius: 20
    color: "transparent"
    Hover { radius: btn.radius; on: btnArea.containsMouse }
    Glyph { anchors.centerIn: parent; name: btn.icon; scale: btn.size }
    MouseArea {
      id: btnArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: btn.clicked()
    }
  }

  // glow: the art's colors, from its corner, inside the island
  ClippingRectangle {
    id: glow
    anchors.fill: parent
    radius: 28
    color: "transparent"
    opacity: root.live ? 0.45 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.base } }
    ColorQuantizer {
      id: quant
      source: root.artFile
      depth: 0
      rescaleSize: 32
      // the art's average, a bit livelier and never too dark or light; kept while the next one is read
      onColorsChanged: {
        const c = colors?.[0];
        if (c)
          glow.tint = Qt.hsla(Math.max(0, c.hslHue), Math.min(1, c.hslSaturation * 1.3), Math.max(0.4, Math.min(0.7, c.hslLightness)), 1);
      }
    }
    property color tint: Theme.accent
    Behavior on tint { ColorAnimation { duration: Theme.base } }
    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: "transparent"
        fillGradient: RadialGradient {
          centerX: cover.x + cover.width / 2; centerY: cover.y + cover.height / 2; centerRadius: 190
          focalX: centerX; focalY: centerY
          GradientStop { position: 0; color: glow.tint }
          GradientStop { position: 0.25; color: Qt.alpha(glow.tint, 0.45) }
          GradientStop { position: 0.6; color: Qt.alpha(glow.tint, 0.08) }
          GradientStop { position: 1; color: "transparent" }
        }
        PathRectangle { width: root.width; height: root.height }
      }
    }
  }

  // art
  ClippingRectangle {
    id: cover
    x: root.pad
    y: root.pad
    width: root.art
    height: root.art
    radius: 14
    color: root.live ? Theme.dim : Qt.alpha(Theme.dim, 0.45)
    Behavior on color { ColorAnimation { duration: Theme.base } }
    Image {
      anchors.fill: parent
      source: root.player?.trackArtUrl ?? ""
      sourceSize.width: 128
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      opacity: root.live && status === Image.Ready ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.base } }
    }
    Label {
      anchors.centerIn: parent
      // optical center
      anchors.verticalCenterOffset: 1
      text: "?"
      color: Theme.accent
      font.pixelSize: Theme.fontLarge
      opacity: root.live ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Theme.base } }
    }
  }

  // title
  Column {
    x: cover.x + cover.width + 14
    anchors.verticalCenter: cover.verticalCenter
    width: bars.x - x - 12
    spacing: 2
    Label {
      width: parent.width
      text: root.player?.trackTitle || "Not playing"
      color: root.live ? Theme.fg : Theme.muted
      font.pixelSize: Theme.fontLarge
    }
    Label {
      width: parent.width
      text: root.player?.trackArtist ?? ""
      color: Theme.muted
      font.weight: Font.Medium
      // empty: the title centers
      height: root.live ? implicitHeight : 0
      opacity: root.live ? 1 : 0
      Behavior on height { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      Behavior on opacity { NumberAnimation { duration: Theme.base } }
    }
  }

  // bars: decorative, flat when paused
  property real amp: playing ? 1 : 0
  Behavior on amp { NumberAnimation { duration: Theme.base; easing.type: Easing.InOutCubic } }
  property real clock: 0
  FrameAnimation {
    running: root.visible && root.amp > 0
    onTriggered: root.clock += frameTime
  }
  Row {
    id: bars
    x: root.width - root.pad - width
    anchors.verticalCenter: cover.verticalCenter
    height: 22
    spacing: 3
    opacity: root.live ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.base } }
    Repeater {
      model: 5
      Rectangle {
        required property int index
        anchors.verticalCenter: parent.verticalCenter
        // fractional heights: whole-pixel centering made them twitch
        anchors.alignWhenCentered: false
        width: 3
        radius: 1.5
        height: 4 + 18 * root.amp * (0.5 + 0.25 * Math.sin(root.clock * (5 + 1.7 * index) + 1.3 * index) + 0.25 * Math.sin(root.clock * (8.3 - 0.9 * index) + 2.1 * index))
        color: glow.tint
      }
    }
  }

  // progress
  Item {
    id: progress
    x: root.pad
    y: cover.y + cover.height + 18
    width: root.width - 2 * root.pad
    height: 20
    enabled: root.live
    opacity: root.live ? 1 : 0.35
    Behavior on opacity { NumberAnimation { duration: Theme.base } }
    Label {
      id: elapsed
      anchors.verticalCenter: parent.verticalCenter
      text: root.time(root.position)
      color: Theme.muted
      font.pixelSize: Theme.fontLabel
      font.features: { "tnum": 1 }
    }
    Label {
      id: left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: root.live && root.length > 0 ? "–" + root.time(root.length - root.position) : "0:00"
      color: Theme.muted
      font.pixelSize: Theme.fontLabel
      font.features: { "tnum": 1 }
    }
    TickSlider {
      x: elapsed.width + 12
      width: left.x - 12 - x
      anchors.verticalCenter: parent.verticalCenter
      value: root.length > 0 ? root.position / root.length : 0
      holdSent: true
      muted: !root.live
      interactive: !!root.player?.canSeek && root.length > 0
      onMoved: v => { if (root.player) root.player.position = v * root.length; }
    }
  }

  // controls
  Item {
    y: progress.y + progress.height + 14
    width: root.width
    height: 40
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 18
      enabled: root.live
      opacity: root.live ? 1 : 0.35
      Behavior on opacity { NumberAnimation { duration: Theme.base } }
      Button { icon: "prev"; size: 1.3; onClicked: root.prev() }
      Button {
        id: playBtn
        property real p: root.playing ? 1 : 0
        Behavior on p { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        onClicked: root.player?.togglePlaying()
        Glyph { anchors.centerIn: parent; name: "pause"; opacity: playBtn.p; scale: (0.6 + 0.4 * playBtn.p) * 1.6 }
        Glyph { anchors.centerIn: parent; name: "play"; opacity: 1 - playBtn.p; scale: (1 - 0.4 * playBtn.p) * 1.6 }
      }
      Button { icon: "next"; size: 1.3; onClicked: root.player?.next() }
    }
    BackButton {
      mode: "player"
      x: root.pad
      anchors.verticalCenter: parent.verticalCenter
    }
  }
}
