import QtQuick
import QtQuick.Effects

// month: weather | calendar
Item {
  id: root
  property date today
  readonly property int pad: 22
  readonly property int cellW: 38
  readonly property int cellH: 32
  readonly property int side: 220
  implicitWidth: 2 * pad + side + 60 + 7 * cellW
  // fixed: six weeks, the most a month needs
  implicitHeight: 2 * pad + 14 + Math.max(weather.implicitHeight, 30 + 24 + 6 * cellH)

  // shown month
  property int year: today.getFullYear()
  property int month: today.getMonth()
  function go(n) {
    const d = new Date(year, month + n, 1);
    year = d.getFullYear();
    month = d.getMonth();
    slide.dir = n > 0 ? 1 : -1;
    slide.restart();
  }
  function home() {
    const n = (today.getFullYear() - year) * 12 + today.getMonth() - month;
    if (n)
      go(n);
  }
  readonly property string todayKey: today.toDateString()
  readonly property int lead: (new Date(year, month, 1).getDay() - Settings.weekStart + 7) % 7

  // back on today each time it opens
  onVisibleChanged: if (visible) {
    searching = false;
    slide.stop();
    grid.shift = 0;
    year = today.getFullYear();
    month = today.getMonth();
  }

  focus: true
  Keys.onEscapePressed: Shell.close("month")
  Keys.onPressed: e => {
    if (e.key === Qt.Key_Left || e.key === Qt.Key_H) go(-1);
    else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) go(1);
    else if (e.key === Qt.Key_T) home();
  }

  component Label: Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.DemiBold
    font.features: { "tnum": 1 }
  }
  // drop + percent
  component Humidity: Row {
    property int value
    property color tint: Theme.dim
    spacing: 2
    Item {
      anchors.verticalCenter: parent.verticalCenter
      width: 12; height: 14
      Glyph { anchors.centerIn: parent; name: "drop"; color: tint; scale: 0.72 }
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: value + "%"
      color: tint
      font.pixelSize: Theme.fontLabel
    }
  }
  // round button, like the power one
  component Button: Rectangle {
    id: btn
    property string icon
    property real turn: 0
    property bool ring: false
    signal clicked()
    width: 30; height: 30; radius: 15
    color: "transparent"
    border.width: ring ? 1 : 0
    border.color: Theme.dim
    Hover { radius: btn.radius; on: area.containsMouse }
    Glyph { anchors.centerIn: parent; name: btn.icon; rotation: btn.turn }
    MouseArea {
      id: area
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: btn.clicked()
    }
  }

  // weather: click to pick a city
  property bool searching: false
  function find() {
    searching = true;
    query.text = "";
    searchBox.sel = 0;
    Weather.matches = [];
    query.forceActiveFocus();
  }
  function done() {
    searching = false;
    root.forceActiveFocus();
  }
  Hover { anchors.fill: weatherArea; radius: 14; on: weatherArea.containsMouse }
  MouseArea {
    id: weatherArea
    visible: !root.searching
    x: root.pad - 10
    y: root.pad - 8
    width: root.side + 20
    height: (Weather.located ? cityRow.y + cityRow.height : 60) + 16
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.find()
  }

  Column {
    id: weather
    x: root.pad
    y: root.pad
    width: root.side
    spacing: 6
    opacity: root.searching ? 0 : 1
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    Row {
      spacing: 12
      // back to the hub
      Button {
        visible: Shell.back === "hub"
        anchors.verticalCenter: parent.verticalCenter
        width: 34; height: 34; radius: 17
        ring: true
        icon: "chevron"
        turn: 180
        onClicked: Shell.close("month")
      }
      Item {
        anchors.verticalCenter: parent.verticalCenter
        visible: Weather.located
        width: 34; height: 34
        Glyph {
          anchors.centerIn: parent
          name: Weather.icon
          color: Theme.accent
          scale: 1.9
        }
      }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        visible: Weather.located
        text: Weather.ready ? Weather.temp + "°" : "--°"
        font.pixelSize: 38
      }
    }
    Label {
      text: !Weather.located ? "Set your city" : Weather.ready ? Weather.text : "Loading weather"
      color: Weather.located ? Theme.muted : Theme.accent
      font.weight: Font.Medium
    }
    Item { width: 1; height: 8 }
    Item {
      id: cityRow
      visible: Weather.located
      width: root.side
      height: city.height
      Label {
        id: city
        width: parent.width - hum.width - 10
        elide: Text.ElideRight
        text: Weather.city.toUpperCase()
        font.pixelSize: Theme.fontLabel
        font.letterSpacing: 0.6
      }
      Humidity {
        id: hum
        anchors.right: parent.right
        anchors.verticalCenter: city.verticalCenter
        visible: Weather.ready
        value: Weather.humidity
        tint: Theme.occupied
      }
    }
    Item { width: 1; height: 4 }
    Rectangle { visible: Weather.located; width: root.side; height: 1; color: Qt.alpha(Theme.dim, 0.55) }
    Item { width: 1; height: 8 }
    // next days
    Row {
      Repeater {
        model: Weather.days
        Column {
          required property var modelData
          width: root.side / 3
          spacing: 6
          Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(modelData.date, "ddd").toUpperCase()
            color: Theme.occupied
            font.pixelSize: Theme.fontLabel
          }
          Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            name: Weather.glyph(modelData.code, true)
            color: Theme.accent
          }
          Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: modelData.max + "°"
          }
          Humidity {
            anchors.horizontalCenter: parent.horizontalCenter
            value: modelData.humidity
          }
        }
      }
    }
  }

  // city search
  Column {
    id: searchBox
    x: root.pad
    y: root.pad
    width: root.side
    spacing: 4
    opacity: root.searching ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    property int sel: 0

    Rectangle {
      width: root.side
      height: 36
      radius: 18
      color: "transparent"
      border.width: 1
      border.color: Theme.dim
      TextInput {
        id: query
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        clip: true
        // default selection
        onTextChanged: {
          searchBox.sel = Weather.manual && text.trim().length >= 3 ? 1 : 0;
          Weather.search(text);
        }
        Keys.onEscapePressed: root.done()
        Keys.onUpPressed: searchBox.sel = Math.max(0, searchBox.sel - 1)
        Keys.onDownPressed: searchBox.sel = Math.min(Math.max(0, results.count - 1), searchBox.sel + 1)
        Keys.onReturnPressed: results.choose(searchBox.sel)
        Text {
          visible: !query.text
          anchors.verticalCenter: parent.verticalCenter
          text: "Search a city"
          color: Theme.muted
          font: query.font
        }
      }
    }
    // results
    Repeater {
      id: results
      model: (Weather.manual ? [{ auto: true, label: "Automatic" + (Weather.auto?.city ? " · " + Weather.auto.city : "") }] : []).concat(Weather.matches)
      function choose(i) {
        const m = model[i];
        if (!m)
          return;
        m.auto ? Weather.useAuto() : Weather.pick({ city: m.city, lat: m.lat, lon: m.lon });
        root.done();
      }
      Item {
        required property var modelData
        required property int index
        width: root.side
        height: 30
        Hover { anchors.fill: parent; radius: 10; on: pickArea.containsMouse || index === searchBox.sel }
        Label {
          x: 12
          width: parent.width - 24
          anchors.verticalCenter: parent.verticalCenter
          text: modelData.label
          color: modelData.auto ? Theme.accent : Theme.fg
          font.weight: Font.Medium
          elide: Text.ElideRight
        }
        MouseArea {
          id: pickArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: results.choose(index)
        }
      }
    }
  }

  // calendar
  Item {
    id: cal
    x: root.pad + root.side + 60
    y: root.pad
    width: 7 * root.cellW
    height: root.height - 2 * root.pad

    WheelHandler {
      onWheel: e => { if (e.angleDelta.y) root.go(e.angleDelta.y > 0 ? -1 : 1); }
    }

    // month, arrows
    Label {
      x: 8
      height: 30
      verticalAlignment: Text.AlignVCenter
      text: Qt.formatDate(new Date(root.year, root.month, 1), "MMMM yyyy").toUpperCase()
      font.pixelSize: Theme.fontMedium
      font.letterSpacing: 0.6
    }
    Row {
      anchors.right: parent.right
      Button { icon: "chevron"; turn: 180; onClicked: root.go(-1) }
      Button { icon: "chevron"; onClicked: root.go(1) }
    }

    // weekdays
    Row {
      y: 30
      Repeater {
        model: ["S", "M", "T", "W", "T", "F", "S", "S"].slice(Settings.weekStart, Settings.weekStart + 7)
        Label {
          required property string modelData
          required property int index
          width: root.cellW
          height: 24
          horizontalAlignment: Text.AlignHCenter
          verticalAlignment: Text.AlignVCenter
          text: modelData
          color: Theme.occupied
          font.pixelSize: Theme.fontLabel
        }
      }
    }

    // days, slide on month change
    Item {
      id: grid
      y: 54
      width: parent.width
      height: 6 * root.cellH
      property real shift: 0
      transform: Translate { x: grid.shift * 18 }
      opacity: 1 - Math.abs(grid.shift)
      SequentialAnimation {
        id: slide
        property int dir: 1
        PropertyAction { target: grid; property: "shift"; value: slide.dir }
        NumberAnimation { target: grid; property: "shift"; to: 0; duration: Theme.base; easing.type: Easing.OutCubic }
      }

      Repeater {
        model: 42
        Item {
          required property int index
          readonly property date d: new Date(root.year, root.month, 1 - root.lead + index)
          readonly property bool inMonth: d.getMonth() === root.month
          readonly property bool isToday: d.toDateString() === root.todayKey
          x: (index % 7) * root.cellW
          y: Math.floor(index / 7) * root.cellH
          width: root.cellW
          height: root.cellH
          // today ring, glowing
          Rectangle {
            visible: parent.isToday
            anchors.centerIn: parent
            width: 28; height: 28; radius: 14
            color: Qt.alpha(Theme.accent, 0.12)
            border.width: 1.5
            border.color: Theme.accent
            layer.enabled: visible
            layer.effect: MultiEffect {
              shadowEnabled: true
              shadowColor: Theme.accent
              shadowBlur: 1
              shadowOpacity: 0.7
              shadowHorizontalOffset: 0
              shadowVerticalOffset: 0
            }
          }
          Label {
            anchors.centerIn: parent
            text: parent.d.getDate()
            color: parent.isToday ? Theme.fg : !parent.inMonth ? Qt.alpha(Theme.dim, 0.55) : parent.d.getDay() % 6 === 0 ? Theme.danger : Theme.fg
          }
        }
      }
    }
  }
}
