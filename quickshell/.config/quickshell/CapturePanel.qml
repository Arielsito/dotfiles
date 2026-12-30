import QtQuick

// capture panel
Item {
  id: root
  readonly property int pad: 22
  readonly property int size: 56
  readonly property int gap: 14
  implicitWidth: 2 * pad + row.width
  implicitHeight: pad + seg.height + 18 + size + 16 + caption.height + pad

  readonly property bool rec: Capture.kind === "rec"
  // keyboard on audio
  property bool onAudio: false
  onVisibleChanged: {
    onAudio = false;
    hovered = "";
    if (visible)
      swap.restart();
  }
  readonly property string focused: onAudio ? "audio" : Capture.option
  // audio hover label
  property string hovered: ""
  onRecChanged: hovered = ""

  function step(d) {
    if (rec && Capture.option === "screen" && d > 0)
      onAudio = true;
    else if (onAudio && d < 0)
      onAudio = false;
    else if (!onAudio)
      Capture.move(d);
  }
  function enter(shift) {
    if (onAudio)
      Capture.cycleAudio();
    else
      Capture.capture(shift);
  }

  focus: true
  Keys.onEscapePressed: {
    if (Capture.hasArea)
      Capture.area = Qt.rect(0, 0, 0, 0);
    else
      Shell.close("capture");
  }
  Keys.onPressed: e => {
    if (e.key === Qt.Key_Left || e.key === Qt.Key_H)
      step(-1);
    else if (e.key === Qt.Key_Right || e.key === Qt.Key_L)
      step(1);
    else if (e.key === Qt.Key_Up || e.key === Qt.Key_Down || e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab || e.key === Qt.Key_K || e.key === Qt.Key_J) {
      onAudio = false;
      Capture.switchKind();
    } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
      if (!e.isAutoRepeat)
        enter(e.modifiers & Qt.ShiftModifier);
    } else {
      return;
    }
    e.accepted = true;
  }

  // screenshot | record
  Rectangle {
    id: seg
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.pad
    width: row.width
    height: 32
    radius: height / 2
    color: "transparent"
    border.width: 1
    border.color: Theme.dim
    // active half
    Rectangle {
      x: 3 + (root.rec ? (seg.width - 6) / 2 : 0)
      Behavior on x { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      y: 3
      width: (seg.width - 6) / 2
      height: seg.height - 6
      radius: height / 2
      color: Qt.alpha(root.rec ? Theme.rec : Theme.accent, 0.16)
      Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.base } }
    }
    Repeater {
      model: ["Screenshot", "Record"]
      Item {
        id: half
        required property string modelData
        required property int index
        readonly property bool on: (index === 1) === root.rec
        x: index * seg.width / 2
        width: seg.width / 2
        height: seg.height
        Text {
          anchors.centerIn: parent
          text: half.modelData
          color: half.on ? (root.rec ? Theme.rec : Theme.accent) : segHover.hovered ? Theme.fg : Theme.muted
          Behavior on color { ColorAnimation { duration: Theme.fast } }
          font.family: Theme.font
          font.pixelSize: Theme.fontLabel
          font.weight: Font.DemiBold
        }
        HoverHandler { id: segHover; cursorShape: Qt.PointingHandCursor }
        TapHandler {
          onTapped: if (!half.on) {
            root.onAudio = false;
            Capture.switchKind();
          }
        }
      }
    }
  }

  Item {
    id: row
    x: root.pad
    y: seg.y + seg.height + 18
    width: 3 * root.size + 2 * root.gap
    height: root.size
    Repeater {
      // audio only in record; screenshot centers the other two
      model: ["area", "screen", "audio"]
      Item {
        id: btn
        required property string modelData
        required property int index
        readonly property string key: modelData
        readonly property bool audio: key === "audio"
        x: index * (root.size + root.gap) + (root.rec || audio ? 0 : (root.size + root.gap) / 2)
        Behavior on x { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        opacity: !audio || root.rec ? 1 : 0
        scale: !audio || root.rec ? 1 : 0.5
        Behavior on opacity { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        Behavior on scale { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        visible: opacity > 0
        readonly property bool chosen: !audio && Capture.option === key
        readonly property bool lit: chosen || root.focused === key || area.containsMouse
        readonly property color tint: root.rec ? Theme.rec : Theme.accent
        width: root.size
        height: root.size

        Rectangle {
          anchors.fill: parent
          radius: width / 2
          color: btn.chosen ? Qt.alpha(btn.tint, 0.14) : "transparent"
          border.width: 1
          border.color: btn.lit ? Qt.alpha(btn.tint, 0.6) : Theme.dim
          Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
          Behavior on border.color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
        }
        // icon swap
        Repeater {
          model: btn.audio ? ["speaker", "mic"] : [btn.modelData]
          Glyph {
            required property string modelData
            anchors.centerIn: parent
            name: modelData
            // no audio: struck
            on: modelData === "speaker" && Capture.audio === "none"
            readonly property bool here: !btn.audio || (Capture.audio === "mic") === (modelData === "mic")
            opacity: here ? 1 : 0
            scale: here ? 1 : 0.5
            Behavior on opacity { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
            Behavior on scale { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
            visible: opacity > 0
            color: btn.lit ? btn.tint : Theme.fg
            Behavior on color { enabled: root.visible; ColorAnimation { duration: Theme.fast } }
          }
        }
        MouseArea {
          id: area
          anchors.fill: parent
          enabled: !btn.audio || root.rec
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onContainsMouseChanged: {
            if (containsMouse && btn.audio)
              root.hovered = btn.key;
            else if (root.hovered === btn.key)
              root.hovered = "";
          }
          onClicked: {
            root.onAudio = false;
            if (btn.audio)
              Capture.cycleAudio();
            else
              Capture.option = btn.key;
          }
          onDoubleClicked: if (!btn.audio) Capture.capture(false)
        }
      }
    }
  }

  // caption
  readonly property var names: ({ area: Capture.hasArea ? Math.round(Capture.area.width * Capture.scale) + " × " + Math.round(Capture.area.height * Capture.scale) : "Drag to select an area", screen: "Screen" })
  readonly property string named: hovered || focused
  readonly property string label: named === "audio" ? ({ none: "No audio", system: "System audio", mic: "Microphone" })[Capture.audio] : names[named] ?? ""
  onLabelChanged: if (visible && !Capture.dragging) swap.restart()
  Connections {
    target: Capture
    enabled: root.visible
    function onDraggingChanged() {
      if (!Capture.dragging)
        swap.restart();
    }
  }
  SequentialAnimation {
    id: swap
    NumberAnimation { target: caption; property: "opacity"; to: 0; duration: Theme.quick / 2 }
    ScriptAction { script: caption.text = root.label || " " }
    ParallelAnimation {
      NumberAnimation { target: caption; property: "opacity"; to: root.label ? 1 : 0; duration: Theme.quick; easing.type: Easing.OutCubic }
      NumberAnimation { target: caption; property: "shift"; from: 4; to: 0; duration: Theme.quick; easing.type: Easing.OutCubic }
    }
  }
  Text {
    id: caption
    property real shift: 0
    anchors.horizontalCenter: parent.horizontalCenter
    y: row.y + root.size + 16 + shift
    width: Math.min(implicitWidth, row.width)
    elide: Text.ElideRight
    text: " "
    opacity: 0
    color: Theme.muted
    font.family: Theme.font
    font.features: { "tnum": 1 }
    font.pixelSize: Theme.fontLabel
    font.weight: Font.Medium
  }
}
