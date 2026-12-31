import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// control center side list
Item {
  id: root
  property string kind
  readonly property int pad: 18

  readonly property string title: ({ wifi: "Wi-Fi", bluetooth: "Bluetooth", output: "Sound output", input: "Microphone", power: "Power", focus: "Focus", awake: "Awake", night: "Night light" })[kind] ?? ""

  // shown kind, stable order; held still while a password is typed
  readonly property var items: {
    if (!asking || !frozen)
      return current;
    const by = new Map(current.map(n => [n.name, n]));
    return frozen.map(k => by.get(k)).filter(Boolean);
  }
  property var frozen: null
  onAskingChanged: frozen = asking ? current.map(n => n.name) : null
  readonly property var current: {
    if (kind === "wifi")
      return Osd.wifiList;
    if (kind === "bluetooth")
      return Control.btList;
    if (kind === "power")
      return Control.profiles.map(p => ({ profile: p })).concat(Osd.hasBattery && Control.hasProfiles ? [{ auto: true }] : []);
    if (kind === "focus")
      return [{ pick: "hour", name: "For 1 hour" }, { pick: "tomorrow", name: "Until tomorrow", sub: "07:00" }, { pick: "off", name: "Until I turn it off" }];
    if (kind === "awake")
      return [{ min: 30, name: "For 30 minutes" }, { min: 60, name: "For 1 hour" }, { min: 120, name: "For 2 hours" }, { min: -1, name: "Until I turn it off" }];
    if (kind === "night")
      return [{ temp: 4500, name: "Light" }, { temp: 4000, name: "Warm" }, { temp: 3500, name: "Warmer" }, { temp: 3000, name: "Warmest" }, { auto: true, name: "On a schedule" }];
    if (kind === "output" || kind === "input")
      return (Pipewire.nodes?.values ?? [])
        .filter(n => n?.audio && !n.isStream && n.isSink === (kind === "output"));
    return [];
  }
  property string asking: ""

  // scan only once the panel is fully out
  readonly property bool scanning: opacity === 1 && Control.panel === kind && (kind !== "bluetooth" || Control.btOn)
  Binding { target: Osd; property: "scanCC"; value: root.scanning && root.kind === "wifi" }
  Binding { target: Control; property: "findCC"; value: root.scanning && root.kind === "bluetooth" }

  onKindChanged: asking = ""
  // a half-typed password never survives closing the list
  Connections {
    target: Control
    function onPanelChanged() { if (Control.panel !== root.kind) root.asking = ""; }
  }

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontMedium
    font.weight: Font.DemiBold
    elide: Text.ElideRight
  }

  // header
  Label {
    id: head
    x: root.pad
    y: root.pad + 4
    // stops before the count and the switch
    width: Math.min(implicitWidth, (count.visible ? count.x : radio.shown ? radio.x : root.width - root.pad) - x - 10)
    text: root.title
    font.pixelSize: Theme.fontTitle
  }
  // radio switch
  Rectangle {
    id: radio
    readonly property bool shown: root.kind === "wifi" || root.kind === "bluetooth"
    readonly property bool available: root.kind === "wifi" ? Control.hasWifi : root.kind === "bluetooth" ? Control.hasBt : true
    readonly property bool on: available && (root.kind === "wifi" ? Control.wifiOn : Control.btOn)
    visible: shown
    opacity: available ? 1 : 0.4
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    anchors.right: parent.right
    anchors.rightMargin: root.pad
    anchors.verticalCenter: head.verticalCenter
    width: 38
    height: 22
    radius: height / 2
    color: on ? Theme.accent : Qt.alpha(Theme.fg, radioArea.containsMouse ? 0.16 : 0.1)
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Rectangle {
      x: radio.on ? radio.width - width - 3 : 3
      anchors.verticalCenter: parent.verticalCenter
      width: 16
      height: 16
      radius: 8
      color: radio.on ? Theme.barBg : Theme.fg
      Behavior on x { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      Behavior on color { ColorAnimation { duration: Theme.fast } }
    }
    MouseArea {
      id: radioArea
      anchors.fill: parent
      enabled: radio.available
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.kind === "wifi" ? Control.toggleWifi() : Control.toggleBt()
    }
  }
  // count, device lists only
  Row {
    id: count
    visible: ["wifi", "bluetooth", "output", "input"].includes(root.kind)
    anchors.right: radio.shown ? radio.left : parent.right
    anchors.rightMargin: radio.shown ? 10 : root.pad
    // radio off: nothing to count
    opacity: radio.shown && !radio.on ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
    anchors.verticalCenter: head.verticalCenter
    spacing: 4
    Counter {
      anchors.verticalCenter: parent.verticalCenter
      prefix: ""
      value: root.items.length
      color: Theme.muted
      size: Theme.fontLabel
      weight: Font.Medium
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: root.kind === "wifi" || root.kind === "bluetooth" ? "nearby" : "available"
      color: Theme.muted
      font.weight: Font.Medium
      font.pixelSize: Theme.fontLabel
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: "· Searching…"
      opacity: root.kind === "bluetooth" && (Control.adapter?.discovering ?? false) ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      color: Theme.muted
      font.weight: Font.Medium
      font.pixelSize: Theme.fontLabel
    }
  }

  // cascade
  readonly property bool live: opacity > 0 && Control.panel === kind
  property real wave: 1
  onLiveChanged: live ? waveAnim.restart() : waveAnim.stop()
  NumberAnimation {
    id: waveAnim
    target: root
    property: "wave"
    from: 0
    to: 1
    duration: Theme.base + 8 * Theme.cascade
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
    height: root.height - y - 10 - (battery.visible ? battery.height + 12 : 0) - (manage.visible ? manage.height + 4 : 0)
    clip: true
    spacing: 2
    boundsBehavior: Flickable.DragAndOvershootBounds
    rebound: Transition {
      NumberAnimation { properties: "x,y"; duration: Theme.rebound; easing.type: Easing.OutCubic }
    }
    displaced: Transition {
      NumberAnimation { properties: "y"; duration: Theme.base; easing.type: Easing.OutCubic }
    }
    // a device that went away fades out
    remove: Transition {
      NumberAnimation { property: "opacity"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }
    }

    // by object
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
      readonly property bool active: !!(it && (root.kind === "power" ? (it.auto ? Control.autoProfile : PowerProfiles.profile === it.profile)
                                   : root.kind === "focus" ? Notifs.focusMode && Notifs.focusPick === it.pick
                                   : root.kind === "awake" ? Control.awake && Control.awakeFor === it.min
                                   : root.kind === "night" ? Control.night && (it.auto ? Control.nightAuto : Control.nightTemp === it.temp)
                                   : root.kind === "wifi" || root.kind === "bluetooth" ? it.connected
                                   : it === (root.kind === "output" ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource)))
      readonly property bool busy: !!(it && (root.kind === "wifi" ? it.stateChanging
                                 : root.kind === "bluetooth" ? it.pairing || it.state === BluetoothDeviceState.Connecting : false))
      readonly property bool asking: root.kind === "wifi" && !!it && root.asking === it.name

      width: ListView.view?.width ?? 0
      height: asking ? 100 : 56
      Behavior on height { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }

      required property int index
      readonly property real lin: Theme.base === 0 ? root.wave : Math.max(0, Math.min(1, (root.wave * (Theme.base + 8 * Theme.cascade) - Math.min(index, 8) * Theme.cascade) / Theme.base))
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
        if (root.kind === "power") {
          it.auto ? Control.setAuto(!Control.autoProfile) : Control.setProfile(it.profile);
        } else if (root.kind === "focus") {
          row.active ? Notifs.toggleFocus() : Notifs.setFocus(it.pick);
        } else if (root.kind === "awake") {
          row.active ? (Control.awake = false) : Control.setAwake(it.min);
        } else if (root.kind === "night") {
          if (it.auto)
            row.active ? Control.setNight(Control.nightTemp, false) : Control.setNight(Control.nightTemp, true);
          else
            row.active ? Control.toggleNight() : Control.setNight(it.temp, Control.nightAuto);
        } else if (root.kind === "wifi") {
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
        BatteryIcon {
          visible: root.kind === "power" && !!row.it?.auto
          anchors.centerIn: parent
          level: Osd.batLevel
          charging: Osd.plugged
          muted: !row.active
        }
        Glyph {
          visible: root.kind !== "wifi" && !(root.kind === "power" && row.it?.auto)
          anchors.centerIn: parent
          level: row.it?.profile ?? 1
          name: root.kind === "power" ? "gauge" : root.kind === "focus" ? "moon" : root.kind === "awake" ? "cup" : root.kind === "night" ? (row.it?.auto ? "timer" : "sunset") : root.kind === "bluetooth" ? "bluetooth" : root.kind === "output" ? "speaker" : "mic"
          on: root.kind === "bluetooth" || (row.active && (root.kind === "awake" || root.kind === "focus" || root.kind === "night"))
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
          text: root.kind === "focus" || root.kind === "awake" || root.kind === "night" ? row.it?.name ?? ""
              : root.kind === "power" ? (row.it?.auto ? "Automatic by battery" : Control.profileNames[row.it?.profile] ?? "")
              : root.kind === "wifi" || root.kind === "bluetooth" ? row.it?.name ?? "" : Control.nodeName(row.it)
        }
        Label {
          width: parent.width
          visible: text !== ""
          color: row.active ? Theme.accent : Theme.muted
          font.weight: Font.Normal
          font.pixelSize: Theme.fontSize
          text: {
            const it = row.it;
            if (!it)
              return "";
            if (root.kind === "focus")
              return row.active && Notifs.focusEnd > 0 ? "Until " + Qt.formatTime(new Date(Notifs.focusEnd), Settings.timeText) : it.sub ?? "";
            if (root.kind === "awake")
              return row.active && Control.awakeFor > 0 ? "Until " + Qt.formatTime(new Date(Control.awakeEnd), Settings.timeText) : "";
            if (root.kind === "night")
              return it.auto ? Control.nightFrom + " – " + Control.nightTo + (row.active ? " · " + Control.nightTemp + " K" : "") : it.temp + " K";
            if (root.kind === "power")
              return it.auto ? (Control.autoProfile ? "Saver unplugged, Balanced plugged" : "Off") : row.active ? "In use" : "";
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
            font.pixelSize: Theme.fontLabel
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
        radius: 10
        color: Qt.darker(Theme.dim, 1.8)
        TextInput {
          id: psk
          anchors.fill: parent
          anchors.leftMargin: 14
          anchors.rightMargin: 14
          verticalAlignment: TextInput.AlignVCenter
          echoMode: TextInput.Password
          color: Theme.fg
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
          clip: true
          onVisibleChanged: visible ? forceActiveFocus() : text = ""
          Keys.onReturnPressed: send()
          Keys.onEnterPressed: send()
          function send() {
            if (!text)
              return;
            if (row.it)
              row.it.connectWithPsk(text);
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

  // nothing to list
  Label {
    readonly property bool off: radio.shown && !radio.on
    x: root.pad
    y: list.y + 18
    width: root.width - 2 * root.pad
    text: !radio.available ? root.title + " unavailable: no adapter" : off ? root.title + " is off" : root.kind === "wifi" ? "No networks nearby" : root.kind === "bluetooth" ? "No devices nearby" : "Nothing available"
    color: Theme.muted
    opacity: root.items.length === 0 && root.live ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.base } }
  }

  // wifi, bluetooth: the rest is in Settings
  Item {
    id: manage
    visible: root.kind === "wifi" || root.kind === "bluetooth"
    x: 8
    width: root.width - 16
    height: 40
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 8
    Rectangle {
      x: root.pad - 8
      width: parent.width - 2 * x
      height: 1
      color: Theme.dim
    }
    Hover { radius: 12; on: manageArea.containsMouse }
    Label {
      x: root.pad - 8
      anchors.verticalCenter: parent.verticalCenter
      text: "Manage…"
      color: Theme.muted
      font.pixelSize: Theme.fontLabel
    }
    Glyph {
      anchors.right: parent.right
      anchors.rightMargin: root.pad - 8
      anchors.verticalCenter: parent.verticalCenter
      name: "chevron"
      scale: 0.7
      color: Theme.muted
    }
    MouseArea {
      id: manageArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        const k = root.kind;
        Control.close();
        Settings.show(k);
      }
    }
  }

  // battery details
  Column {
    id: battery
    visible: root.kind === "power" && Osd.hasBattery
    x: root.pad
    anchors.bottom: parent.bottom
    anchors.bottomMargin: root.pad + 4
    spacing: 4
    Label {
      text: "Battery"
      color: Theme.muted
      font.pixelSize: Theme.fontLabel
    }
    Label {
      text: Osd.batPercent + (Control.batTime ? " · " + Control.batTime : "")
    }
    Label {
      visible: Control.batHealth !== ""
      text: "Health " + Control.batHealth
      color: Theme.muted
      font.weight: Font.Medium
      font.pixelSize: Theme.fontSize
    }
  }
}
