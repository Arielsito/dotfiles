import QtQuick
import QtQuick.Effects

// today: time, date, week
Item {
  id: root
  readonly property int pad: 22
  implicitWidth: 300
  implicitHeight: col.implicitHeight + 2 * pad

  property date today
  // bar draws time
  property bool showTime: true
  readonly property int timeSize: 40
  readonly property real timeX: col.x + head.x + time.x
  // rec dot lands left of the time
  property bool rec: false
  readonly property real recX: col.x + head.x + 6
  readonly property real recY: col.y + head.y + time.y + time.height / 2
  readonly property real timeY: col.y + head.y
  // am/pm sits above the date
  readonly property real merX: col.x + head.x + date.x + date.leftPadding
  readonly property real merY: col.y + head.y + date.y + mer.y


  // time + date: back to the bar
  Hover { anchors.fill: timeArea; radius: 14; on: timeArea.containsMouse }
  MouseArea {
    id: timeArea
    x: col.x + head.x - 10
    y: root.timeY - 8
    width: head.width + 20
    height: head.height + 16
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: Hub.close()
  }

  Column {
    id: col
    x: root.pad
    y: root.pad
    width: root.implicitWidth - 2 * root.pad
    spacing: 18

    Row {
      id: head
      anchors.horizontalCenter: parent.horizontalCenter
      Item {
        width: root.rec ? 22 : 0
        height: 1
        Behavior on width { enabled: root.visible; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      }
      Text {
        id: time
        text: Qt.formatDateTime(root.today, Settings.timeFormat)
        opacity: root.showTime ? 1 : 0
        Behavior on opacity { enabled: root.visible; NumberAnimation { duration: Theme.base } }
        color: Theme.fg
        font.family: Theme.font
        font.features: { "tnum": 1 }
        font.pixelSize: root.timeSize
        font.weight: Font.DemiBold
      }
      Text {
        id: date
        anchors.baseline: time.baseline
        leftPadding: 10
        text: Qt.formatDate(root.today, "ddd, MMM d")
        color: Theme.muted
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
        // am/pm
        Text {
          id: mer
          x: date.leftPadding
          y: -height
          opacity: root.showTime && Settings.ampm ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: Theme.base } }
          text: Qt.formatDateTime(root.today, "AP")
          color: Theme.accent
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
          font.weight: Font.Medium
        }
      }
    }

    // week dial: opens the month
    Item {
      id: dial
      // centered on the visible days
      Hover { anchors.fill: dialArea; radius: 14; on: dialArea.containsMouse }
      MouseArea {
        id: dialArea
        anchors.centerIn: parent
        // the numbers sit high in the dial
        anchors.verticalCenterOffset: -2
        width: 5 * dial.step + 8
        height: parent.height + 12
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Shell.toggle("month", Shell.output, "hub")
      }
      width: parent.width
      height: 42
      readonly property int day: Math.floor((root.today.getTime() - root.today.getTimezoneOffset() * 60000) / 86400000)
      property real pos: day
      Behavior on pos { NumberAnimation { duration: Theme.drum; easing.type: Easing.OutCubic } }
      readonly property real step: 38

      Repeater {
        model: 7
        Column {
          id: cell
          required property int index
          readonly property int d: Math.round(dial.pos) - 3 + index
          readonly property real off: d - dial.pos
          readonly property date date: new Date(d * 86400000)
          // 1 at the center
          readonly property real c: Math.max(0, 1 - Math.abs(off))
          readonly property color tint: Qt.rgba(Theme.muted.r + (Theme.accent.r - Theme.muted.r) * c, Theme.muted.g + (Theme.accent.g - Theme.muted.g) * c, Theme.muted.b + (Theme.accent.b - Theme.muted.b) * c, 1)
          x: dial.width / 2 + off * dial.step - width / 2
          width: 40
          spacing: 4
          // ±2 days, the next fades in
          readonly property real far: Math.abs(off)
          opacity: far <= 2 ? 1 - 0.3 * far : Math.max(0, 0.4 * (2.7 - far) / 0.7)
          visible: opacity > 0
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property string name: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][parent.date.getUTCDay()]
            text: parent.c > 0.5 ? name.toUpperCase() : name.charAt(0)
            color: parent.tint
            font.family: Theme.font
            font.pixelSize: Theme.fontSmall
            font.weight: Font.DemiBold
          }
          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: parent.date.getUTCDate()
            color: parent.tint
            // drawn at the big size, shrunk for the rest: today stays sharp in its glow layer
            scale: (1 + 0.25 * parent.c) / 1.25
            transformOrigin: Item.Top
            font.family: Theme.font
            font.features: { "tnum": 1 }
            font.pixelSize: Theme.fontMedium * 1.25
            font.weight: parent.c > 0.5 ? Font.Bold : Font.Medium
            // glow
            layer.enabled: parent.c > 0 && root.visible
            layer.effect: MultiEffect {
              shadowEnabled: true
              shadowColor: Theme.accent
              shadowBlur: 1
              shadowOpacity: cell.c
              shadowHorizontalOffset: 0
              shadowVerticalOffset: 0
            }
          }
        }
      }
    }
  }
}
