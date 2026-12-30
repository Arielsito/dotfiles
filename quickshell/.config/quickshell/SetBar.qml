import QtQuick

// bar and hub: clock, week, weather
Column {
  id: root
  width: parent?.width ?? 0
  spacing: 14
  // from the hub's weather: straight to the search
  function focusCity() { query.focusIn(); }

  SettingCard {
    SettingRow {
      line: false
      title: "Clock"
      Choice {
        options: [{ label: "24 h", value: "24h" }, { label: "12 h", value: "12h" }]
        value: Settings.v.clock.format
        onPicked: v => Settings.set("clock", { format: v })
      }
    }
    SettingRow {
      title: "Week starts on"
      Choice {
        options: [{ label: "Sunday", value: "sunday" }, { label: "Monday", value: "monday" }]
        value: Settings.v.clock.weekStart
        onPicked: v => Settings.set("clock", { weekStart: v })
      }
    }
    SettingRow {
      title: "Temperature"
      Choice {
        options: [{ label: "°C", value: "C" }, { label: "°F", value: "F" }]
        value: Settings.unit
        onPicked: v => Settings.set("weather", { unit: v })
      }
    }
  }

  // city: automatic by IP, or searched
  SettingCard {
    SettingRow {
      line: false
      title: "City"
      sub: (Weather.city || "Unknown") + (Weather.manual ? "" : " · automatic")
      Row {
        spacing: 8
        // back to the IP one
        Item {
          width: autoText.implicitWidth + 28
          height: 32
          opacity: Weather.manual ? 1 : 0
          visible: opacity > 0
          Behavior on opacity { NumberAnimation { duration: Theme.fast } }
          activeFocusOnTab: visible
          Keys.onSpacePressed: Weather.useAuto()
          Keys.onReturnPressed: Weather.useAuto()
          Keys.onEnterPressed: Weather.useAuto()
          Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: "transparent"
            border.width: 1
            border.color: parent.activeFocus || autoArea.containsMouse ? Qt.alpha(Theme.ui.accent, 0.6) : Theme.ui.dim
            Behavior on border.color { ColorAnimation { duration: Theme.fast } }
          }
          Text {
            id: autoText
            anchors.centerIn: parent
            text: "Automatic"
            color: Theme.ui.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontLabel
            font.weight: Font.Medium
          }
          MouseArea {
            id: autoArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Weather.useAuto()
          }
        }
        Field {
          id: query
          width: 220
          placeholder: "Search a city"
          saveOnBlur: false
          arrows: results.count > 0 && edited.trim().length >= 3
          property int sel: 0
          onEditedChanged: {
            sel = 0;
            Weather.search(edited);
          }
          onUp: sel = Math.max(0, sel - 1)
          onDown: sel = Math.min(results.count - 1, sel + 1)
          onAccepted: results.choose(sel)
        }
      }
    }
    // results under it, they grow in; or what the search is doing
    Item {
      id: found
      // as Weather counts it: spaces left out
      readonly property bool asked: query.edited.replace(/\s+/g, "").length >= 3
      width: parent.width
      height: asked ? (results.count ? resultCol.height : 34) + 12 : 0
      clip: true
      opacity: asked ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.fast } }
      // reduced motion: the space at once
      Behavior on height { enabled: !Settings.reduced; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
      Repeater {
        model: [true, false]
        Text {
          required property bool modelData
          x: 22
          height: 34
          verticalAlignment: Text.AlignVCenter
          // searching, or how it ended; they cross-fade
          opacity: found.asked && !results.count && !!Weather.loading === modelData ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: Theme.fast } }
          text: modelData ? "Searching…" : Weather.failed ? "Couldn't search, check the connection" : "Nothing found"
          color: Theme.ui.muted
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
        }
      }
      Column {
        id: resultCol
        x: 10
        width: parent.width - 20
        Repeater {
          id: results
          readonly property var found: Weather.matches.slice(0, 5)
          model: results.found
          function choose(i) {
            const m = results.found[i];
            if (!m)
              return;
            Weather.pick({ city: m.city, lat: m.lat, lon: m.lon });
            query.edited = "";
          }
          Item {
            id: res
            required property var modelData
            required property int index
            width: resultCol.width
            height: 34
            Hover { color: Theme.ui.hover; radius: 12; on: resArea.containsMouse || res.index === query.sel }
            Text {
              x: 12
              width: parent.width - 24
              anchors.verticalCenter: parent.verticalCenter
              text: res.modelData.label
              color: Theme.ui.fg
              elide: Text.ElideRight
              font.family: Theme.font
              font.pixelSize: Theme.fontSize
            }
            MouseArea {
              id: resArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: results.choose(res.index)
            }
          }
        }
      }
    }
  }
}
