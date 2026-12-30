import QtQuick
import Quickshell.Widgets
import Quickshell.Services.UPower

Row {
  id: root
  spacing: 10

  // shot: the picture
  ClippingRectangle {
    visible: Osd.noticeImage !== ""
    anchors.verticalCenter: parent.verticalCenter
    height: 28
    width: Math.round(Math.max(28, Math.min(52, height * (thumb.implicitWidth / Math.max(1, thumb.implicitHeight)))))
    radius: 6
    color: Theme.dim
    Image {
      id: thumb
      anchors.fill: parent
      source: visible ? Themes.url(Osd.noticeImage) : ""
      sourceSize.height: 56
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
    }
  }

  Item {
    visible: Osd.noticeImage === ""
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
    // rec
    Rectangle {
      visible: Osd.noticeIcon === "rec"
      anchors.centerIn: parent
      width: 8
      height: 8
      radius: 4
      color: Theme.rec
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

  // shot: open it in satty
  Rectangle {
    visible: Osd.noticeImage !== ""
    anchors.verticalCenter: parent.verticalCenter
    width: editText.implicitWidth + 24
    height: 28
    radius: height / 2
    color: editHover.hovered ? Qt.alpha(Theme.accent, 0.16) : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    border.width: 1
    border.color: editHover.hovered ? Qt.alpha(Theme.accent, 0.6) : Theme.dim
    Text {
      id: editText
      anchors.centerIn: parent
      text: "Edit"
      color: editHover.hovered ? Theme.accent : Theme.fg
      font.family: Theme.font
      font.pixelSize: Theme.fontLabel
      font.weight: Font.DemiBold
    }
    HoverHandler { id: editHover; cursorShape: Qt.PointingHandCursor }
    TapHandler {
      onTapped: {
        Capture.editor(Osd.noticeImage);
        Osd.active = false;
      }
    }
  }
}
