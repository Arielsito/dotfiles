import QtQuick
import Quickshell.Services.UPower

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
    ModeIcon {
      visible: Osd.noticeIcon === "run"
      anchors.centerIn: parent
      mode: "run"
      color: Osd.noticeUrgent ? Theme.danger : Theme.fg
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
    font.features: { "tnum": 1 }
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
  }

  Text {
    visible: text !== ""
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, 320)
    elide: Text.ElideRight
    text: Osd.noticeDetail
    color: Theme.occupied
    font.family: Theme.font
    font.features: { "tnum": 1 }
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
  }
}
