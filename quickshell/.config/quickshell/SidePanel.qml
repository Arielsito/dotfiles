import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire

// wifi, bluetooth, output or input list beside the control center
Item {
  id: root
  property string kind
  readonly property int pad: 18

  readonly property string title: ({ wifi: "Wi-Fi", bluetooth: "Bluetooth", output: "Sound output", input: "Microphone" })[kind] ?? ""

  // shown kind, stable order
  readonly property var items: {
    if (kind === "wifi")
      return (Osd.wifiDev?.networks?.values ?? [])
        .filter(n => n?.name)
        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || a.name.localeCompare(b.name));
    if (kind === "bluetooth")
      return (Bluetooth.devices?.values ?? [])
        .filter(d => d?.name && d.name !== d.address?.replace(/:/g, "-"))
        .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name));
    if (kind === "output" || kind === "input")
      return (Pipewire.nodes?.values ?? [])
        .filter(n => n?.audio && !n.isStream && n.isSink === (kind === "output"));
    return [];
  }
  property string asking: ""

  // scan only once the panel is fully out
  readonly property bool scanning: opacity === 1 && Control.panel === kind
  onScanningChanged: {
    if (kind === "wifi" && Osd.wifiDev)
      Osd.wifiDev.scannerEnabled = scanning;
    if (kind === "bluetooth" && Control.adapter)
      Control.adapter.discovering = scanning;
  }

  onKindChanged: asking = ""
  Component.onDestruction: {
    if (kind === "wifi" && Osd.wifiDev)
      Osd.wifiDev.scannerEnabled = false;
    if (kind === "bluetooth" && Control.adapter)
      Control.adapter.discovering = false;
  }
  // a half-typed password never survives closing the list
  Connections {
    target: Control
    function onPanelChanged() { if (Control.panel !== root.kind) root.asking = ""; }
  }

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: 14
    font.weight: Font.DemiBold
    elide: Text.ElideRight
  }

  // header
  Label {
    id: head
    x: root.pad
    y: root.pad + 4
    text: root.title
    font.pixelSize: 16
  }
  // count rolls like the workspace drum; "nearby" / "available" need no plural
  Row {
    anchors.right: parent.right
    anchors.rightMargin: root.pad
    anchors.verticalCenter: head.verticalCenter
    spacing: 4
    Counter {
      anchors.verticalCenter: parent.verticalCenter
      prefix: ""
      value: root.items.length
      color: Theme.muted
      size: 12
      weight: Font.Medium
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: root.kind === "wifi" || root.kind === "bluetooth" ? "nearby" : "available"
      color: Theme.muted
      font.weight: Font.Medium
      font.pixelSize: 12
    }
  }

  // rows cascade in each time the list shows up, as in the history
  readonly property int cascade: 40
  readonly property bool live: opacity > 0 && Control.panel === kind
  property real wave: 1
  onLiveChanged: if (live) waveAnim.restart()
  NumberAnimation {
    id: waveAnim
    target: root
    property: "wave"
    from: 0
    to: 1
    duration: Theme.base + 8 * root.cascade
  }

  // spring at the edges, as in the history
  property real kick: 0
  SequentialAnimation {
    id: kickAnim
    property real dir: 1
    NumberAnimation { target: root; property: "kick"; to: kickAnim.dir; duration: Theme.quick; easing.type: Easing.OutQuad }
    NumberAnimation { target: root; property: "kick"; to: 0; duration: Theme.rebound; easing.type: Easing.OutCubic }
  }
  function bump(dir) {
    if (kickAnim.running)
      return;
    kickAnim.dir = dir;
    kickAnim.restart();
  }

  ListView {
    id: list
    x: 8
    y: head.y + head.height + 12
    width: root.width - 16
    height: root.height - y - 10
    clip: true
    spacing: 2
    boundsBehavior: Flickable.DragAndOvershootBounds
    rebound: Transition {
      NumberAnimation { properties: "x,y"; duration: Theme.rebound; easing.type: Easing.OutCubic }
    }
    displaced: Transition {
      NumberAnimation { properties: "y"; duration: Theme.base; easing.type: Easing.OutCubic }
    }

    // by object, so rescans move rows instead of rebuilding them
    model: ScriptModel { values: root.items }

    Translate {
      id: shift
      y: root.kick * 28
    }
    Component.onCompleted: contentItem.transform = [shift]

    WheelHandler {
      target: null
      blocking: false
      onWheel: e => {
        if (e.angleDelta.y > 0 && list.atYBeginning)
          root.bump(1);
        else if (e.angleDelta.y < 0 && list.atYEnd)
          root.bump(-1);
      }
    }

    delegate: Item {
      id: row
      required property var modelData
      readonly property var it: modelData
      readonly property bool active: !!(it && (root.kind === "wifi" || root.kind === "bluetooth" ? it.connected
                                   : it === (root.kind === "output" ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource)))
      readonly property bool busy: !!(it && (root.kind === "wifi" ? it.stateChanging
                                 : root.kind === "bluetooth" ? it.pairing || it.state === BluetoothDeviceState.Connecting : false))
      readonly property bool asking: root.kind === "wifi" && !!it && root.asking === it.name

      width: ListView.view?.width ?? 0
      height: asking ? 100 : 56
      Behavior on height { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }

      required property int index
      readonly property real lin: Math.max(0, Math.min(1, (root.wave * (Theme.base + 8 * root.cascade) - Math.min(index, 8) * root.cascade) / Theme.base))
      // a row found later (scan) drops in on its own
      property real born: 1
      NumberAnimation on born { id: bornAnim; running: false; from: 0; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }
      Component.onCompleted: if (root.live && root.wave === 1) bornAnim.start()
      readonly property real enter: (1 - Math.pow(1 - lin, 3)) * born
      opacity: enter
      transform: [
        Translate { y: -10 * (1 - row.enter) },
        Scale { origin.x: row.width / 2; xScale: 0.96 + 0.04 * row.enter; yScale: xScale }
      ]

      function pick() {
        if (!it)
          return;
        if (root.kind === "wifi") {
          if (it.connected)
            return;
          if (it.known || it.security === WifiSecurityType.Open)
            it.connect();
          else
            root.asking = root.asking === it.name ? "" : it.name;
        } else if (root.kind === "bluetooth") {
          it.connected ? it.disconnect() : it.connect();
        } else if (root.kind === "output") {
          Pipewire.preferredDefaultAudioSink = it;
        } else {
          Pipewire.preferredDefaultAudioSource = it;
        }
      }

      MouseArea {
        id: hover
        width: parent.width
        height: 56
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.pick()
      }

      Rectangle {
        anchors.fill: parent
        radius: 12
        color: Qt.alpha(Theme.fg, hover.containsMouse || off.containsMouse || row.asking ? 0.06 : 0)
        Behavior on color { ColorAnimation { duration: Theme.quick } }
      }

      // icon tile, accent when in use
      Rectangle {
        id: tile
        x: 10
        y: 10
        width: 36
        height: 36
        radius: 9
        color: row.active ? Qt.alpha(Theme.accent, 0.16) : Theme.dim
        Behavior on color { ColorAnimation { duration: Theme.fast } }

        WifiIcon {
          visible: root.kind === "wifi"
          anchors.centerIn: parent
          signal: root.kind === "wifi" && row.it ? Math.round(row.it.signalStrength * 100) : -1
          tint: row.active ? Theme.accent : Theme.fg
          unlit: Theme.occupied
        }
        Glyph {
          visible: root.kind !== "wifi"
          anchors.centerIn: parent
          name: root.kind === "bluetooth" ? "bluetooth" : root.kind === "output" ? "speaker" : "mic"
          on: root.kind === "bluetooth"
          color: row.active ? Theme.accent : Theme.occupied
        }
      }

      Column {
        anchors.left: tile.right
        anchors.leftMargin: 12
        anchors.right: tail.left
        anchors.rightMargin: 10
        y: 28 - height / 2
        spacing: 2
        Label {
          width: parent.width
          text: root.kind === "wifi" || root.kind === "bluetooth" ? row.it?.name ?? "" : Control.nodeName(row.it)
        }
        Label {
          width: parent.width
          color: row.active ? Theme.accent : Theme.muted
          font.weight: Font.Normal
          font.pixelSize: 13
          text: {
            const it = row.it;
            if (!it)
              return "";
            if (row.busy)
              return "Connecting…";
            if (root.kind === "wifi")
              return it.connected ? "Connected" : it.known ? "Saved" : it.security === WifiSecurityType.Open ? "Open" : "Secured";
            if (root.kind === "bluetooth")
              return (it.connected ? "Connected" : it.paired ? "Paired" : "Nearby") + (it.batteryAvailable ? " · " + Math.round(it.battery * 100) + "%" : "");
            return row.active ? "In use" : it.description ?? "";
          }
        }
      }

      // disconnect
      Item {
        id: tail
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: 28 - height / 2
        width: root.kind === "wifi" && row.active ? discText.implicitWidth + 24 : 0
        height: 28

        Rectangle {
          visible: parent.width > 0
          anchors.fill: parent
          radius: 14
          color: off.containsMouse ? Qt.alpha(Theme.fg, 0.08) : "transparent"
          border.width: 1
          border.color: Theme.dim
          Behavior on color { ColorAnimation { duration: Theme.quick } }
          Label {
            id: discText
            anchors.centerIn: parent
            text: "Disconnect"
            font.pixelSize: 12
          }
          MouseArea {
            id: off
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Osd.wifiDev?.disconnect()
          }
        }
      }

      // password
      Rectangle {
        visible: row.asking
        opacity: row.height > 80 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        x: tile.x + tile.width + 12
        y: 58
        width: parent.width - x - 10
        height: 32
        radius: 16
        color: "transparent"
        border.width: 1
        border.color: psk.activeFocus ? Theme.accent : Theme.dim
        TextInput {
          id: psk
          anchors.fill: parent
          anchors.leftMargin: 14
          anchors.rightMargin: 14
          verticalAlignment: TextInput.AlignVCenter
          echoMode: TextInput.Password
          color: Theme.fg
          font.family: Theme.font
          font.pixelSize: 13
          clip: true
          onVisibleChanged: visible ? forceActiveFocus() : text = ""
          Keys.onReturnPressed: {
            if (!text)
              return;
            row.it?.connectWithPsk(text);
            text = "";
            root.asking = "";
          }
          Keys.onEscapePressed: {
            text = "";
            root.asking = "";
          }
          Text {
            visible: !psk.text
            anchors.verticalCenter: parent.verticalCenter
            text: "Password"
            color: Theme.muted
            font: psk.font
          }
        }
      }
    }
  }
}
