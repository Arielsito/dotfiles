import QtQuick
import Quickshell.Services.UPower

Item {
  id: root
  readonly property int pad: 22
  readonly property int gap: 12
  implicitWidth: 460
  implicitHeight: col.implicitHeight + 2 * pad

  focus: true
  Keys.onEscapePressed: Control.panel ? Control.panel = "" : Control.close()

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
    elide: Text.ElideRight
  }

  // big tile: icon toggles, text opens its panel (later)
  component BigTile: Rectangle {
    id: big
    property string icon
    property string title
    property string sub
    property bool on
    property string panel
    signal toggled()
    property Component glyph
    readonly property bool open: panel !== "" && Control.panel === panel
    height: 76
    radius: 24
    color: on ? Theme.accent : "transparent"
    border.width: on ? 0 : 1
    border.color: Theme.dim
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Item {
      id: bIcon
      x: 22
      width: 22
      height: 22
      anchors.verticalCenter: parent.verticalCenter
      Loader {
        anchors.centerIn: parent
        sourceComponent: big.glyph ?? plain
      }
      Component {
        id: plain
        Glyph {
          name: big.icon
          on: big.on
          scale: 22 / 18
          color: big.on ? Theme.barBg : Theme.fg
        }
      }
      MouseArea {
        anchors.fill: parent
        anchors.margins: -10
        cursorShape: Qt.PointingHandCursor
        onClicked: big.toggled()
      }
    }

    // text opens the side panel, right click anywhere too
    MouseArea {
      id: bText
      anchors.fill: parent
      anchors.leftMargin: 54
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: Control.openPanel(big.panel)
    }
    MouseArea {
      width: 54
      height: parent.height
      acceptedButtons: Qt.RightButton
      onClicked: Control.openPanel(big.panel)
    }

    Glyph {
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      name: "chevron"
      color: big.on ? Theme.barBg : Theme.muted
      opacity: bText.containsMouse || big.open ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    }

    Column {
      anchors.left: bIcon.right
      anchors.leftMargin: 14
      anchors.right: parent.right
      anchors.rightMargin: 30
      anchors.verticalCenter: parent.verticalCenter
      spacing: 1
      Label {
        width: parent.width
        text: big.title
        color: big.on ? Theme.barBg : Theme.fg
        font.pixelSize: 16
      }
      Label {
        width: parent.width
        text: big.sub
        color: big.on ? Qt.alpha(Theme.barBg, 0.7) : Theme.muted
        font.weight: Font.Medium
        font.pixelSize: 13
      }
    }
  }

  // small tile
  component SmallTile: Rectangle {
    id: small
    property string icon
    property real level: 1
    property string title
    property bool on
    property color tint: Theme.accent
    signal clicked()
    height: 52
    radius: 26
    color: on ? Qt.alpha(small.tint, 0.08) : "transparent"
    border.width: 1
    border.color: on ? Qt.alpha(small.tint, 0.5) : Theme.dim
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    Row {
      x: 8
      anchors.verticalCenter: parent.verticalCenter
      spacing: 8
      // lit disc behind the icon while on
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 18
        color: small.on ? small.tint : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Glyph {
          anchors.centerIn: parent
          name: small.icon
          level: small.level
          on: small.on
          color: small.on ? Theme.barBg : Theme.fg
        }
      }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, small.width - 62)
        text: small.title
        font.pixelSize: 14
        font.features: { "tnum": 1 }
      }
    }
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: small.clicked()
    }
  }

  // label, device chip, percent, tick slider
  component SliderRow: Column {
    id: srow
    property string icon
    property string title
    property string device
    property real value
    property bool muted
    property string panel
    signal moved(real v)
    signal iconClicked()
    width: parent.width
    spacing: 10

    Item {
      width: parent.width
      height: 30
      Glyph {
        id: sIcon
        anchors.verticalCenter: parent.verticalCenter
        name: srow.icon
        on: srow.muted
        color: srow.muted ? Theme.muted : Theme.fg
        MouseArea {
          anchors.fill: parent
          anchors.margins: -6
          cursorShape: Qt.PointingHandCursor
          onClicked: srow.iconClicked()
        }
      }
      Label {
        anchors.left: sIcon.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: srow.title
        font.pixelSize: 15
      }
      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Rectangle {
          visible: srow.device !== ""
          height: 30
          width: Math.min(chip.implicitWidth, 180) + 40
          radius: 15
          color: "transparent"
          border.width: 1
          border.color: Theme.dim
          Label {
            id: chip
            x: 12
            width: parent.width - 38
            anchors.verticalCenter: parent.verticalCenter
            text: srow.device
            color: Theme.muted
            font.pixelSize: 13
          }
          Glyph {
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            name: "chevron"
            color: Theme.muted
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Control.openPanel(srow.panel)
          }
        }
        Rectangle {
          height: 30
          width: 54
          radius: 15
          color: "transparent"
          border.width: 1
          border.color: Theme.dim
          Label {
            anchors.centerIn: parent
            text: Math.round(srow.value * 100) + "%"
            color: srow.muted ? Theme.muted : Theme.fg
            font.pixelSize: 13
            font.features: { "tnum": 1 }
          }
        }
      }
    }

    TickSlider {
      width: parent.width
      value: srow.value
      muted: srow.muted
      onMoved: v => srow.moved(v)
    }
  }

  Column {
    id: col
    x: root.pad
    y: root.pad
    width: root.width - 2 * root.pad
    spacing: 16

    // header
    Item {
      width: parent.width
      height: 34
      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        visible: Osd.hasBattery
        BatteryIcon {
          anchors.verticalCenter: parent.verticalCenter
          level: Osd.batLevel
          charging: Osd.plugged
        }
        Label {
          text: Osd.batPercent
          font.pixelSize: 17
          font.features: { "tnum": 1 }
        }
        Label {
          anchors.baseline: parent.children[1].baseline
          text: Control.batTime
          color: Theme.muted
          font.weight: Font.Medium
          font.pixelSize: 13
        }
      }
      // lock steps aside for the new-notification dot
      Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Notifs.unseen ? 26 : 0
        Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        width: 34; height: 34; radius: 17
        color: lockArea.containsMouse ? Qt.alpha(Theme.fg, 0.08) : "transparent"
        border.width: 1
        border.color: Theme.dim
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Glyph { anchors.centerIn: parent; name: "lock" }
        MouseArea {
          id: lockArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Control.lock()
        }
      }
    }

    // big tiles
    Row {
      spacing: root.gap
      BigTile {
        width: (col.width - root.gap) / 2
        glyph: WifiIcon {
          scale: 1.2
          signal: Osd.wifiSignal
          wifiOff: Osd.wifiOff
          tint: Theme.barBg
          unlit: Qt.alpha(Theme.barBg, 0.3)
          cut: Theme.barBg
        }
        title: "Wi-Fi"
        panel: "wifi"
        sub: !Control.wifiOn ? "Off" : Osd.ssid || "Not connected"
        on: Control.wifiOn
        onToggled: Control.toggleWifi()
      }
      BigTile {
        width: (col.width - root.gap) / 2
        icon: "bluetooth"
        title: "Bluetooth"
        panel: "bluetooth"
        sub: !Control.btOn ? "Off" : Control.btDevice ? Control.btDevice.name : "On"
        on: Control.btOn
        onToggled: Control.toggleBt()
      }
    }

    // small tiles
    Grid {
      columns: 3
      spacing: root.gap
      readonly property real w: (col.width - 2 * root.gap) / 3
      SmallTile {
        width: parent.w
        icon: "gauge"
        level: Control.profileLevel
        title: Control.profileName
        on: PowerProfiles.profile !== PowerProfile.Balanced
        onClicked: Control.cycleProfile()
      }
      SmallTile {
        width: parent.w
        icon: "moon"
        title: "Focus"
        on: Notifs.focusMode
        onClicked: Notifs.toggleFocus()
      }
      SmallTile {
        width: parent.w
        icon: "cup"
        title: "Awake"
        on: Control.awake
        onClicked: Control.awake = !Control.awake
      }
      SmallTile {
        width: parent.w
        icon: "sunset"
        title: "Night"
        on: Control.night
        onClicked: Control.toggleNight()
      }
      SmallTile {
        width: parent.w
        icon: "camera"
        title: "Shot"
        onClicked: Control.screenshot()
      }
      SmallTile {
        width: parent.w
        icon: "record"
        title: Control.recording ? Control.recTime : "Record"
        on: Control.recording
        tint: Theme.red
        onClicked: Control.toggleRecord()
      }
    }

    Item { width: 1; height: 2 }

    SliderRow {
      icon: "speaker"
      title: "Sound"
      panel: "output"
      device: Control.nodeName(Control.sink)
      value: Control.sink?.audio?.volume ?? 0
      muted: Control.sink?.audio?.muted ?? false
      onMoved: v => { if (Control.sink?.audio) { Control.sink.audio.muted = false; Control.sink.audio.volume = v; } }
      onIconClicked: if (Control.sink?.audio) Control.sink.audio.muted = !Control.sink.audio.muted
    }

    SliderRow {
      icon: "mic"
      title: "Microphone"
      panel: "input"
      device: Control.nodeName(Control.source)
      value: Control.source?.audio?.volume ?? 0
      muted: Control.source?.audio?.muted ?? false
      onMoved: v => { if (Control.source?.audio) { Control.source.audio.muted = false; Control.source.audio.volume = v; } }
      onIconClicked: if (Control.source?.audio) Control.source.audio.muted = !Control.source.audio.muted
    }

    SliderRow {
      icon: "sun"
      title: "Brightness"
      visible: Osd.hasBacklight
      value: Osd.brightness
      onMoved: v => Osd.setBrightness(v)
    }
  }
}
