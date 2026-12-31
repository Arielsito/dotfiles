import QtQuick
import Quickshell.Services.UPower

Item {
  id: root
  readonly property int pad: 22
  readonly property int gap: 12
  implicitWidth: 520
  implicitHeight: col.implicitHeight + 2 * pad
  // bar draws the battery
  property bool showBattery: true
  property real batIn: 1
  readonly property real batX: col.x + batRow.x + ccBat.x
  readonly property real batY: col.y + header.y + batRow.y + ccBat.y

  focus: true
  Keys.onEscapePressed: Control.panel ? Control.panel = "" : Control.close()

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
    elide: Text.ElideRight
  }

  // big tile
  component BigTile: Rectangle {
    id: big
    property string icon
    property string title
    property string sub
    property bool on
    property string panel
    // no adapter: dimmed, says so, does nothing
    property bool available: true
    signal toggled()
    property Component glyph
    readonly property bool open: panel !== "" && Control.panel === panel
    height: 76
    radius: 24
    color: on ? Theme.accent : "transparent"
    border.width: on ? 0 : 1
    border.color: Theme.dim
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    opacity: available ? 1 : 0.5
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    Hover { radius: big.radius; on: bText.containsMouse || iconArea.containsMouse }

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
        id: iconArea
        anchors.fill: parent
        anchors.margins: -10
        enabled: big.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: big.toggled()
      }
    }

    // text opens the side panel, right click anywhere too
    MouseArea {
      id: bText
      anchors.fill: parent
      anchors.leftMargin: 54
      enabled: big.available
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: Control.openPanel(big.panel)
    }
    MouseArea {
      width: 54
      height: parent.height
      enabled: big.available
      acceptedButtons: Qt.RightButton
      onClicked: Control.openPanel(big.panel)
    }

    Glyph {
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      name: "chevron"
      color: big.on ? Theme.barBg : Theme.muted
      // always there, so it reads as expandable; not when unavailable
      opacity: !big.available ? 0 : bText.containsMouse || big.open ? 1 : 0.5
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
        font.pixelSize: Theme.fontTitle
      }
      Label {
        width: parent.width
        text: big.available ? big.sub : "Unavailable"
        color: big.on ? Qt.alpha(Theme.barBg, 0.7) : Theme.muted
        font.weight: Font.Medium
        font.pixelSize: Theme.fontSize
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
    // right click opens it
    property string panel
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
        width: Math.min(implicitWidth, small.width - 62 - (small.panel ? 22 : 0))
        text: small.title
        font.pixelSize: Theme.fontMedium
        font.features: { "tnum": 1 }
      }
    }
    Hover { radius: small.radius; on: sArea.containsMouse || sMore.containsMouse }
    MouseArea {
      id: sArea
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: Qt.PointingHandCursor
      onClicked: e => e.button === Qt.RightButton ? (small.panel && Control.openPanel(small.panel)) : small.clicked()
    }
    // panel: the chevron opens it
    MouseArea {
      id: sMore
      visible: small.panel !== ""
      anchors.right: parent.right
      width: 34
      height: parent.height
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Control.openPanel(small.panel)
    }
    Glyph {
      visible: small.panel !== ""
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      name: "chevron"
      color: Theme.muted
      opacity: sMore.containsMouse || Control.panel === small.panel ? 1 : 0.5
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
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
    property bool iconClickable: panel !== ""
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
        Hover { anchors.margins: -6; radius: 15; on: sIconArea.containsMouse }
        MouseArea {
          id: sIconArea
          enabled: srow.iconClickable
          anchors.fill: parent
          anchors.margins: -6
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: srow.iconClicked()
        }
      }
      Label {
        anchors.left: sIcon.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: srow.title
        font.pixelSize: Theme.fontLarge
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
            font.pixelSize: Theme.fontSize
          }
          Glyph {
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            name: "chevron"
            color: Theme.muted
          }
          Hover { radius: 15; on: chipArea.containsMouse }
          MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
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
            font.pixelSize: Theme.fontSize
            font.features: { "tnum": 1 }
          }
        }
      }
    }

    TickSlider {
      width: parent.width
      value: srow.value
      silenced: srow.muted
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
      id: header
      width: parent.width
      height: 34
      // battery: power panel
      Hover { anchors.fill: batRow; anchors.margins: -8; radius: 12; on: batArea.containsMouse }
      MouseArea {
        id: batArea
        visible: batRow.visible
        anchors.fill: batRow
        anchors.margins: -8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Control.openPanel("power")
      }
      // back to the hub
      Rectangle {
        id: back
        visible: Shell.back === "hub"
        anchors.verticalCenter: parent.verticalCenter
        width: 34; height: 34; radius: 17
        color: "transparent"
        border.width: 1
        border.color: Theme.dim
        Hover { radius: 17; on: backArea.containsMouse }
        Glyph { anchors.centerIn: parent; name: "chevron"; rotation: 180 }
        MouseArea {
          id: backArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Shell.close("control")
        }
      }
      Row {
        id: batRow
        x: back.visible ? back.width + 12 : 0
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        visible: Osd.hasBattery
        BatteryIcon {
          id: ccBat
          // bar draws it
          opacity: root.showBattery ? 1 : 0
          anchors.verticalCenter: parent.verticalCenter
          level: Osd.batLevel
          charging: Osd.plugged
        }
        Label {
          id: batPercent
          opacity: root.batIn
          text: Osd.batPercent
          font.pixelSize: 17
          font.features: { "tnum": 1 }
        }
        Label {
          anchors.baseline: batPercent.baseline
          text: Control.batTime
          opacity: root.batIn
          color: Theme.muted
          font.weight: Font.Medium
          font.pixelSize: Theme.fontSize
        }
      }
      // power
      Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Notifs.unseen ? 26 : 0
        Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        width: 34; height: 34; radius: 17
        color: "transparent"
        border.width: 1
        border.color: Theme.dim
        Hover { radius: 17; on: powerArea.containsMouse }
        Glyph { anchors.centerIn: parent; name: "power" }
        MouseArea {
          id: powerArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          // terminal: no way back
          onClicked: Shell.toggle("power", Shell.output)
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
          // off: the tile is clear, the icon light
          tint: Control.wifiOn && Control.hasWifi ? Theme.barBg : Theme.fg
          unlit: Control.wifiOn && Control.hasWifi ? Qt.alpha(Theme.barBg, 0.3) : Theme.dim
          cut: Theme.barBg
        }
        title: "Wi-Fi"
        panel: "wifi"
        sub: !Control.wifiOn ? "Off" : Osd.ssid || "Not connected"
        available: Control.hasWifi
        on: Control.wifiOn && available
        onToggled: Control.toggleWifi()
      }
      BigTile {
        width: (col.width - root.gap) / 2
        icon: "bluetooth"
        title: "Bluetooth"
        panel: "bluetooth"
        sub: !Control.btOn ? "Off" : Control.btDevice ? Control.btDevice.name : "On"
        available: Control.hasBt
        on: Control.btOn && available
        onToggled: Control.toggleBt()
      }
    }

    // small tiles; without the profile tile, Shot and Record share the last row
    Flow {
      width: col.width + 0.5
      spacing: root.gap
      readonly property real w: (col.width - 2 * root.gap) / 3
      readonly property real half: (col.width - root.gap) / 2
      SmallTile {
        visible: Control.hasProfiles
        width: parent.w
        icon: "gauge"
        level: Control.profileLevel
        title: Control.profileName
        on: PowerProfiles.profile !== PowerProfile.Balanced
        panel: "power"
        onClicked: Control.cycleProfile()
      }
      SmallTile {
        width: parent.w
        icon: "moon"
        title: "Focus"
        on: Notifs.focusMode
        panel: "focus"
        onClicked: Notifs.toggleFocus()
      }
      SmallTile {
        width: parent.w
        icon: "cup"
        title: "Awake"
        on: Control.awake
        panel: "awake"
        onClicked: Control.awake ? (Control.awake = false) : Control.setAwake(-1)
      }
      SmallTile {
        width: parent.w
        icon: "sunset"
        title: "Night"
        on: Control.night
        panel: "night"
        onClicked: Control.toggleNight()
      }
      SmallTile {
        width: Control.hasProfiles ? parent.w : parent.half
        icon: "camera"
        title: "Shot"
        onClicked: Control.screenshot()
      }
      SmallTile {
        width: Control.hasProfiles ? parent.w : parent.half
        icon: "record"
        title: Control.recording ? Control.recTime : "Record"
        on: Control.recording
        tint: Theme.rec
        onClicked: Control.recording ? Control.toggleRecord() : Capture.openFrom("rec", "control")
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
      onMoved: v => Control.setVolume(Control.sink, v)
      onIconClicked: Control.toggleMute(Control.sink)
    }

    SliderRow {
      icon: "mic"
      title: "Microphone"
      panel: "input"
      device: Control.nodeName(Control.source)
      value: Control.source?.audio?.volume ?? 0
      muted: Control.source?.audio?.muted ?? false
      onMoved: v => Control.setVolume(Control.source, v)
      onIconClicked: Control.toggleMute(Control.source)
    }

    SliderRow {
      icon: "sun"
      title: "Brightness"
      visible: Osd.dimmable
      value: Osd.screenBrightness
      onMoved: v => Osd.setScreenBrightness(v)
    }
  }
}
