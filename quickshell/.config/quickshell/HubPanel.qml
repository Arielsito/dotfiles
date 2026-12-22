import QtQuick
import Quickshell.Widgets
import Quickshell.Services.Mpris

// hub: now playing | today | status
Item {
  id: root
  property date today
  property bool showTime: true
  readonly property alias day: center
  readonly property int side: 260
  // shared countdown
  property bool lendTimer: false
  readonly property real timerX: status.x + sys.x + slot.x + count.x
  readonly property real timerY: status.y + sys.y + slot.y + count.y
  implicitWidth: 2 * side + center.implicitWidth
  implicitHeight: center.implicitHeight

  focus: true
  Keys.onEscapePressed: Hub.close()
  Keys.onReturnPressed: Shell.toggle("month", Shell.output, "hub")

  readonly property var player: {
    const ps = Mpris.players?.values ?? [];
    return ps.find(p => p.isPlaying) ?? ps[0] ?? null;
  }

  // round button, like the power one
  component Button: Rectangle {
    id: btn
    property string icon
    property bool ring: false
    signal clicked()
    width: 30; height: 30; radius: 15
    color: "transparent"
    border.width: ring ? 1 : 0
    border.color: Theme.dim
    Hover { radius: btn.radius; on: btnArea.containsMouse }
    Glyph { anchors.centerIn: parent; name: btn.icon }
    MouseArea {
      id: btnArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: btn.clicked()
    }
  }

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
    elide: Text.ElideRight
  }

  // now playing: opens its own panel
  Item {
    x: playing.x - 10
    y: playing.y - 10
    width: playing.width + 20
    height: playing.height + 20
    Hover { radius: 22; on: npArea.containsMouse }
    MouseArea {
      id: npArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Shell.toggle("player", Shell.output, "hub")
    }
  }
  Row {
    id: playing
    x: Math.round((root.side - width) / 2)
    anchors.verticalCenter: parent.verticalCenter
    spacing: 14
    ClippingRectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: 76
      height: 76
      radius: 16
      color: root.player ? Theme.dim : Qt.alpha(Theme.dim, 0.45)
      Behavior on color { ColorAnimation { duration: Theme.base } }
      Image {
        id: cover
        anchors.fill: parent
        opacity: root.player && cover.status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
        source: root.player?.trackArtUrl ?? ""
        sourceSize.width: 152
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
      }
      Label {
        anchors.centerIn: parent
        // optical center
        anchors.verticalCenterOffset: 1
        text: "?"
        color: Theme.accent
        font.pixelSize: Theme.fontLarge
        opacity: root.player ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
      }
      // paused
      Rectangle {
        opacity: root.player && !root.player.isPlaying ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
        anchors.centerIn: parent
        width: 26; height: 26; radius: 13
        color: Qt.alpha(Theme.bg, 0.7)
        Row {
          anchors.centerIn: parent
          spacing: 3
          Rectangle { width: 3; height: 10; radius: 1; color: Theme.fg }
          Rectangle { width: 3; height: 10; radius: 1; color: Theme.fg }
        }
      }
    }
    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: 130
      spacing: 2
      Label {
        width: parent.width
        text: root.player?.trackTitle || "Not playing"
        color: root.player ? Theme.fg : Theme.muted
      }
      Label {
        width: parent.width
        text: root.player?.trackArtist ?? ""
        color: Theme.muted
        font.weight: Font.Medium
        // empty: the title centers
        height: root.player ? implicitHeight : 0
        opacity: root.player ? 1 : 0
        Behavior on height { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
      }
      // controls
      Row {
        enabled: !!root.player
        opacity: root.player ? 1 : 0.35
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
        x: -6
        topPadding: 4
        spacing: 2
        // prev / restart
        Button {
          icon: "prev"
          onClicked: {
            const p = root.player;
            if (!p)
              return;
            if (p.canSeek && p.position > 3)
              p.position = 0;
            else
              p.previous();
          }
        }
        Button {
          id: playBtn
          property real p: root.player?.isPlaying ? 1 : 0
          Behavior on p { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
          onClicked: root.player?.togglePlaying()
          Glyph { anchors.centerIn: parent; name: "pause"; opacity: playBtn.p; scale: 0.6 + 0.4 * playBtn.p }
          Glyph { anchors.centerIn: parent; name: "play"; opacity: 1 - playBtn.p; scale: 1 - 0.4 * playBtn.p }
        }
        Button {
          icon: "next"
          onClicked: root.player?.next()
        }
      }
    }
  }

  TodayPanel {
    id: center
    x: root.side
    today: root.today
    showTime: root.showTime
    rec: Control.recording
  }

  // status
  Column {
    id: status
    // same edge margin as now playing
    x: root.width - playing.x - width
    anchors.verticalCenter: parent.verticalCenter
    spacing: 14

    // notifications
    Row {
      anchors.right: parent.right
      spacing: 10
      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: Notifs.fresh ? Notifs.fresh + " new" : "All caught up"
        color: Notifs.fresh ? Theme.fg : Theme.muted
      }
      Button {
        width: 34; height: 34; radius: 17
        ring: true
        icon: "bell"
        onClicked: Shell.toggle("history", Shell.output, "hub")
      }
    }

    // wifi, battery
    Item {
      id: sys
      // right edge on the bell's
      anchors.right: parent.right
      width: icons.implicitWidth
      height: icons.implicitHeight
      Hover { anchors.fill: iconsArea; radius: 10; on: iconsArea.containsMouse }
      Row {
        id: icons
        spacing: 10
        WifiIcon {
          anchors.verticalCenter: parent.verticalCenter
          signal: Osd.wifiSignal
          wifiOff: Osd.wifiOff
        }
        BatteryIcon {
          anchors.verticalCenter: parent.verticalCenter
          visible: Osd.hasBattery
          level: Osd.batLevel
          charging: Osd.plugged
        }
        Label {
          anchors.verticalCenter: parent.verticalCenter
          visible: Osd.hasBattery
          leftPadding: -4
          text: Osd.batPercent
          font.features: { "tnum": 1 }
        }
      }
      MouseArea {
        id: iconsArea
        anchors.fill: parent
        anchors.margins: -8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Shell.toggle("control", Shell.output, "hub")
      }

      // timer
      Item {
        id: slot
        anchors.right: parent.left
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        width: Countdown.active ? count.implicitWidth : 18
        height: 18
        Behavior on width { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        Hover { anchors.fill: timerArea; radius: 10; on: timerArea.containsMouse }
        Glyph {
          anchors.centerIn: parent
          name: "timer"
          color: Theme.muted
          opacity: Countdown.active ? 0 : 1
          Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        }
        Label {
          id: count
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: Countdown.text
          color: Countdown.paused ? Theme.muted : Theme.accent
          font.features: { "tnum": 1 }
          // lent: the bar's countdown flies here instead
          opacity: Countdown.active && !root.lendTimer ? 1 : 0
          Behavior on opacity { enabled: !root.lendTimer; NumberAnimation { duration: Theme.fast } }
        }
        MouseArea {
          id: timerArea
          anchors.fill: parent
          anchors.margins: -8
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Shell.toggle("timer", Shell.output, "hub")
        }
      }
    }
  }
}
