import QtQuick
import Quickshell.Services.UPower

// [icon  Text  detail] shown in the middle piece for events: battery low,
// charger plugged / unplugged, wifi connected / disconnected. Driven by Osd.notify().
Row {
  id: root
  spacing: 10

  Item {
    anchors.verticalCenter: parent.verticalCenter
    width: 25
    height: 15

    BatteryIcon {
      visible: Osd.noticeIcon === "battery"
      anchors.centerIn: parent
      level: Osd.batLevel
      charging: Osd.plugged
    }
    WifiIcon {
      visible: Osd.noticeIcon === "wifi"
      anchors.centerIn: parent
      signal: Osd.wifiSignal
      wifiOff: Osd.wifiOff
    }
  }

  Text {
    anchors.verticalCenter: parent.verticalCenter
    text: Osd.noticeText
    color: Osd.noticeUrgent ? Theme.danger : Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
  }

  Text {
    visible: text !== ""
    anchors.verticalCenter: parent.verticalCenter
    text: Osd.noticeDetail
    color: Theme.occupied
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
  }
}
