import QtQuick
import Quickshell.Widgets
import Quickshell.Services.Mpris

// hub: now playing | today | status
Item {
  id: root
  property date today
  property bool showTime: true
  readonly property alias day: center
  readonly property int pad: 22
  readonly property int side: 200
  implicitWidth: 2 * side + center.implicitWidth
  implicitHeight: center.implicitHeight

  focus: true
  Keys.onEscapePressed: Hub.close()

  readonly property var player: {
    const ps = Mpris.players.values;
    return ps.find(p => p.isPlaying) ?? ps[0] ?? null;
  }

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
    elide: Text.ElideRight
  }

  // now playing
  Row {
    x: root.pad
    anchors.verticalCenter: parent.verticalCenter
    spacing: 12
    ClippingRectangle {
      width: 48
      height: 48
      radius: 12
      color: Theme.dim
      Image {
        anchors.fill: parent
        visible: !!root.player
        source: root.player?.trackArtUrl ?? ""
        sourceSize.width: 96
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
      }
      // paused
      Rectangle {
        visible: !!root.player && !root.player.isPlaying
        anchors.centerIn: parent
        width: 22; height: 22; radius: 11
        color: Qt.alpha(Theme.bg, 0.7)
        Row {
          anchors.centerIn: parent
          spacing: 3
          Rectangle { width: 2.5; height: 9; radius: 1; color: Theme.fg }
          Rectangle { width: 2.5; height: 9; radius: 1; color: Theme.fg }
        }
      }
    }
    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: root.side - root.pad - 60
      spacing: 2
      Label {
        width: parent.width
        text: root.player?.trackTitle || "Not playing"
        color: root.player ? Theme.fg : Theme.muted
      }
      Label {
        width: parent.width
        visible: !!root.player
        text: root.player?.trackArtist ?? ""
        color: Theme.muted
        font.weight: Font.Medium
      }
    }
  }

  TodayPanel {
    id: center
    x: root.side
    today: root.today
    showTime: root.showTime
  }

  // status
  Column {
    anchors.right: parent.right
    anchors.rightMargin: root.pad
    anchors.verticalCenter: parent.verticalCenter
    spacing: 14

    // notifications
    Item {
      anchors.right: parent.right
      width: news.implicitWidth
      height: news.implicitHeight
      Hover { anchors.fill: newsArea; radius: 10; on: newsArea.containsMouse }
      Label {
        id: news
        text: Notifs.fresh ? Notifs.fresh + " new" : "All caught up"
        color: Notifs.fresh ? Theme.fg : Theme.muted
      }
      MouseArea {
        id: newsArea
        anchors.fill: parent
        anchors.margins: -8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Shell.toggle("history", Shell.output)
      }
    }

    // wifi, battery
    Item {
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
      }
      MouseArea {
        id: iconsArea
        anchors.fill: parent
        anchors.margins: -8
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Shell.toggle("control", Shell.output)
      }
    }
  }
}
