import QtQuick
import Quickshell

// polkit prompt
Item {
  id: root
  readonly property int pad: 22
  implicitWidth: 400
  implicitHeight: hint.y + hint.height + pad + (details ? action.height + 8 : 0)

  // shown copy, kept while the island closes
  property var d: ({ message: "", icon: "", action: "" })
  function take() {
    const f = Polkit.flow;
    if (f)
      d = { message: f.message, icon: f.iconName ? Quickshell.iconPath(f.iconName, true) : "", action: f.actionId };
  }
  property bool details: false
  // kept while the island closes
  property string other: ""
  Connections {
    target: Polkit
    function onOtherChanged() {
      if (Polkit.flow)
        root.other = Polkit.other;
    }
    function onFlowChanged() {
      if (!Polkit.flow)
        return;
      root.take();
      root.other = Polkit.other;
      root.details = false;
      field.reset();
    }
    function onFailed() {
      if (root.visible)
        field.fail();
    }
  }
  Component.onCompleted: {
    take();
    other = Polkit.other;
  }

  focus: true
  // printable keys only, 128 max; esc cancels even while checking
  Keys.onPressed: e => {
    e.accepted = true;
    if (e.key === Qt.Key_Escape)
      Polkit.cancel();
    else if (Polkit.checking || Polkit.ok || !Polkit.flow)
      return;
    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
      Polkit.submit();
    else if (e.key === Qt.Key_Backspace)
      Polkit.buffer = Polkit.buffer.slice(0, -1);
    // printable text; AltGr may come as Ctrl+Alt, a lone Ctrl or Alt is a shortcut
    else if (e.text && !/[\x00-\x1f\x7f]/.test(e.text) && [0, Qt.ControlModifier | Qt.AltModifier].includes(e.modifiers & (Qt.ControlModifier | Qt.AltModifier)) && Polkit.buffer.length < 128)
      Polkit.buffer += e.text;
  }

  // icon: the app's, or a lock
  Rectangle {
    id: tile
    x: root.pad
    y: root.pad
    width: 36
    height: 36
    radius: 9
    color: Theme.dim
    Image {
      visible: root.d.icon !== ""
      anchors.centerIn: parent
      width: 22
      height: 22
      source: root.d.icon
      sourceSize: Qt.size(44, 44)
      smooth: true
      mipmap: true
    }
    Glyph {
      visible: root.d.icon === ""
      anchors.centerIn: parent
      name: "lock"
      color: Theme.fg
    }
  }

  Column {
    id: lines
    x: tile.x + tile.width + 12
    y: root.pad + Math.max(0, (tile.height - height) / 2)
    width: root.width - x - root.pad
    spacing: 2
    Text {
      width: parent.width
      text: "Authentication required"
      color: Theme.fg
      elide: Text.ElideRight
      font.family: Theme.font
      font.pixelSize: Theme.fontMedium
      font.weight: Font.DemiBold
    }
    Text {
      width: parent.width
      visible: text !== ""
      text: root.d.message
      textFormat: Text.PlainText
      color: Theme.muted
      wrapMode: Text.Wrap
      maximumLineCount: 3
      elide: Text.ElideRight
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
    }
  }

  // field: full width, outlined
  readonly property real fieldY: Math.max(tile.y + tile.height, lines.y + lines.height) + 18
  Rectangle {
    id: field
    // sent dots stay while checking
    readonly property int count: Polkit.checking || Polkit.ok ? Polkit.held : Polkit.buffer.length
    property real shakeGoal: 0
    EdgeSpring {
      id: spring
      snap: !root.visible
      damping: Theme.bounce
      goal: [field.shakeGoal]
    }
    x: Math.round(root.pad + spring.edge[0])
    y: root.fieldY
    width: root.width - 2 * root.pad
    height: 40
    radius: 10
    color: "transparent"
    border.width: 1
    border.color: Polkit.wrong ? Theme.danger : Polkit.ok ? Theme.accent : Theme.occupied
    Behavior on border.color { ColorAnimation { duration: Theme.base } }

    Text {
      x: 18
      anchors.verticalCenter: parent.verticalCenter
      // pam's own prompt when it asks for something else
      width: parent.width - 36
      elide: Text.ElideRight
      text: ((Polkit.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password") + (root.other ? " for " + root.other : "")
      color: Theme.muted
      opacity: field.count ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
      font.family: Theme.font
      font.pixelSize: Theme.fontSize
    }
    // dots: each grows in its own slot, none move
    Item {
      anchors.fill: parent
      anchors.leftMargin: 18
      anchors.rightMargin: 18
      clip: true
      opacity: Polkit.checking ? 0.45 : 1
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      // a visible answer (a code, not a password) shows as text
      Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: Polkit.flow?.responseVisible ?? false
        text: Polkit.buffer
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
      }
      // past the width the dots slide left, the newest stays in view
      Item {
        visible: !(Polkit.flow?.responseVisible ?? false)
        height: parent.height
        x: Math.min(0, parent.width - (field.count * 14 - 6))
        Behavior on x { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        Repeater {
          model: 128
          Rectangle {
            required property int index
            readonly property bool on: index < field.count
            x: index * 14
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Theme.fg
            scale: on ? 1 : 0
            opacity: on ? 1 : 0
            visible: opacity > 0
            Behavior on scale { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
          }
        }
      }
    }

    // wrong password: a short shake
    function fail() {
      steps = [-14, 11, -7, 4, 0];
      step.restart();
    }
    function reset() {
      step.stop();
      steps = [];
      shakeGoal = 0;
    }
    property var steps: []
    Timer {
      id: step
      interval: 60
      repeat: true
      onTriggered: {
        if (field.steps.length) {
          field.shakeGoal = field.steps[0];
          field.steps = field.steps.slice(1);
        } else {
          stop();
        }
      }
    }
  }

  // wrong password
  Text {
    id: wrong
    anchors.horizontalCenter: parent.horizontalCenter
    y: field.y + field.height + 10
    // pam's message (locked out, a hint) over the plain one
    readonly property string extra: Polkit.flow?.supplementaryMessage ?? ""
    width: Math.min(implicitWidth, root.width - 2 * root.pad)
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.Wrap
    text: extra || "Wrong password, try again"
    color: !extra || (Polkit.flow?.supplementaryIsError ?? true) ? Theme.danger : Theme.muted
    opacity: (Polkit.wrong || !!extra) && root.visible ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
    font.family: Theme.font
    font.pixelSize: Theme.fontLabel
  }

  // esc, details
  Text {
    id: hint
    x: root.pad
    y: wrong.y + wrong.height + 10
    text: "Esc to cancel"
    color: Theme.muted
    font.family: Theme.font
    font.pixelSize: Theme.fontTiny
  }
  Row {
    anchors.right: parent.right
    anchors.rightMargin: root.pad
    y: hint.y
    spacing: 4
    HoverHandler { id: more; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.details = !root.details }
    Repeater {
      model: ["Details", "›"]
      Text {
        required property string modelData
        required property int index
        text: modelData
        color: more.hovered ? Theme.fg : Theme.muted
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        rotation: index === 1 && root.details ? 90 : 0
        Behavior on rotation { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        font.family: Theme.font
        font.pixelSize: Theme.fontTiny
      }
    }
  }
  // action id
  Text {
    id: action
    x: root.pad
    y: hint.y + hint.height + 8
    width: root.width - 2 * root.pad
    text: root.d.action
    textFormat: Text.PlainText
    wrapMode: Text.WrapAnywhere
    color: Theme.muted
    opacity: root.details ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
    visible: opacity > 0
    font.family: Theme.mono
    font.pixelSize: Theme.fontTiny
  }
}
