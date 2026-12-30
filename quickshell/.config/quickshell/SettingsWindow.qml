import QtQuick
import Quickshell

// settings window: sidebar of sections, the section on the right
FloatingWindow {
  id: win
  title: "Settings"
  implicitWidth: 900
  implicitHeight: 620
  minimumSize: Qt.size(900, 620)
  maximumSize: Qt.size(900, 620)
  color: Theme.ui.base
  visible: Settings.open
  // closed by niri
  onVisibleChanged: {
    if (!visible) {
      Settings.open = false;
      reset.held = false;
      target = "";
      search.edited = "";
    }
    shown = 0;
    if (visible) {
      flick.contentY = 0;
      enter.restart();
      root.forceActiveFocus();
    }
  }

  // sections without their hardware are left out
  // shortcut: a section vanishing while open shifts the selection by one, fine while adapters are built in
  readonly property var sections: [
    { id: "wifi", file: "SetWifi.qml", icon: "wifi", name: "Wi-Fi", sub: "Networks, their details, forget.", keys: [], ok: !!Osd.wifiDev },
    { id: "bluetooth", file: "SetBluetooth.qml", icon: "bluetooth", name: "Bluetooth", sub: "Your devices, pair new ones, forget.", keys: [], ok: !!Control.adapter },
    { id: "appearance", file: "SetAppearance.qml", icon: "palette", name: "Appearance", sub: "Dark or light, the terminal and the wallpapers.", keys: ["appearance"] },
    { id: "bar", file: "SetBar.qml", icon: "clock", name: "Bar and Hub", sub: "The clock, the week and the weather.", keys: ["clock", "weather"] },
    { id: "launcher", file: "SetLauncher.qml", icon: "grid", name: "Launcher", sub: "Apps hidden from All apps.", keys: ["launcher"] },
    { id: "motion", file: "SetMotion.qml", icon: "motion", name: "Motion", sub: "How fast things move.", keys: ["motion"] },
    { id: "notifications", file: "SetNotifs.qml", icon: "bell", name: "Notifications", sub: "How long they stay, grouping and rules per app.", keys: ["notifications"] },
    { id: "power", file: "SetPower.qml", icon: "lockLine", name: "Power and lock", sub: "When the screen dims, locks, turns off and sleeps.", keys: ["idle", "lock"] },
    { id: "shortcuts", file: "SetShortcuts.qml", icon: "keyboard", name: "Shortcuts", sub: "Your keyboard shortcuts.", keys: [] },
    { id: "about", file: "SetAbout.qml", icon: "info", name: "About", sub: "Versions and the dotfiles.", keys: [] }
  ].filter(x => x.ok !== false)
  function at(id) { return Math.max(0, sections.findIndex(x => x.id === id)); }
  property int sel: 0
  // the page on screen; follows sel after the fade
  property int page: 0
  onSelChanged: {
    reset.held = false;
    target = "";
    swap.restart();
  }

  // the hub's weather opens here on the city search
  property bool cityFocus: false
  Connections {
    target: Settings
    function onWantChanged() {
      if (!Settings.want)
        return;
      const i = at(Settings.want);
      win.cityFocus = Settings.want === "bar";
      Settings.want = "";
      // straight to it, no fade from the last section
      win.sel = i;
      swap.stop();
      pageArea.opacity = 1;
      win.page = i;
      flick.contentY = 0;
      win.takeCity();
    }
  }
  function takeCity() {
    if (cityFocus && visible && rows.item && rows.item.focusCity) {
      cityFocus = false;
      rows.item.focusCity();
    }
  }
  // search: every row, its section and words people may type
  readonly property var index: [
    { t: "Wi-Fi", p: "wifi", k: "network wireless internet forget password ip dns advanced nmtui" }, { t: "Saved, not nearby", p: "wifi", k: "network forget known" },
    { t: "Bluetooth", p: "bluetooth", k: "devices pair unpair forget headphones battery" }, { t: "Pair new device", p: "bluetooth", k: "add connect search" },
    { t: "Mode", p: "appearance", k: "dark light theme" }, { t: "Terminal opacity", p: "appearance", k: "foot transparency alpha" }, { t: "Window blur", p: "appearance", k: "niri transparency glass" }, { t: "Inactive window opacity", p: "appearance", k: "niri dim transparency unfocused" }, { t: "Wallpaper folder", p: "appearance", k: "background pictures" },
    { t: "Clock", p: "bar", k: "24 12 hour time am pm format" }, { t: "Week starts on", p: "bar", k: "sunday monday calendar" }, { t: "Temperature", p: "bar", k: "celsius fahrenheit weather unit" }, { t: "City", p: "bar", k: "weather location" },
    { t: "Hidden apps", p: "launcher", k: "all apps grid show unhide" },
    { t: "Speed", p: "motion", k: "animation fast slow" }, { t: "Reduced motion", p: "motion", k: "animation morph fade accessibility" },
    { t: "Duration", p: "notifications", k: "popup time seconds" }, { t: "Group within", p: "notifications", k: "grouping stack" }, { t: "Per app", p: "notifications", k: "mute hide rules apps" },
    { t: "Dim the screen", p: "power", k: "idle brightness" }, { t: "Lock", p: "power", k: "idle" }, { t: "Turn the screen off", p: "power", k: "idle display monitor" }, { t: "Suspend", p: "power", k: "sleep battery idle" }, { t: "Lock message", p: "power", k: "text" },
    { t: "Shortcuts", p: "shortcuts", k: "keys binds keyboard niri" },
    { t: "niri", p: "about", k: "about versions" }, { t: "Quickshell", p: "about", k: "about versions shell" }, { t: "Qt", p: "about", k: "about versions" }, { t: "Dotfiles", p: "about", k: "repo github" }
  ]
  property string query: ""
  readonly property var hits: {
    const q = Weather.plain(query).replace(/\s+/g, "");
    if (!q)
      return [];
    // fuzzy, the title counts double over the section and its words
    const words = r => (sections[at(r.p)].name + " " + r.k).split(" ").map(w => Weather.fuzzy(q, Weather.plain(w)));
    return index
      .filter(r => sections.some(x => x.id === r.p))
      .map(r => ({ r: r, s: Math.max(2 * Weather.fuzzy(q, Weather.plain(r.t).replace(/\s+/g, "")), ...words(r)) }))
      .filter(x => x.s >= 0)
      .sort((a, b) => b.s - a.s)
      .slice(0, 7)
      .map(x => x.r);
  }
  property int hit: 0
  onHitsChanged: hit = 0
  // the row a search picked, found once its page is loaded
  property string target: ""
  function choose(r) {
    if (!r)
      return;
    search.edited = "";
    root.forceActiveFocus();
    const i = at(r.p);
    if (sel !== i)
      sel = i;
    target = r.t;
    if (page === i && !swap.running)
      findTarget();
  }
  function findTarget() {
    if (!target || !rows.item)
      return;
    // a row first, else a heading or button with that text
    const walk = (it, hit) => {
      if (hit(it))
        return it;
      for (const c of it.children) {
        const f = walk(c, hit);
        if (f)
          return f;
      }
      return null;
    };
    const row = walk(rows.item, it => it.title === win.target && it.glow !== undefined)
      ?? walk(rows.item, it => (it.text === win.target || it.title === win.target) && it.visible);
    target = "";
    if (row) {
      // the page was just loaded: place its rows before measuring
      for (let p = row.parent; p; p = p.parent)
        if (p.forceLayout)
          p.forceLayout();
      flick.reveal(row);
      if (row.flash)
        row.flash();
    }
  }
  function inside(item) {
    for (let p = item; p; p = p.parent)
      if (p === root)
        return true;
    return false;
  }
  // Tab past the fold scrolls to it
  readonly property Item focused: root.Window.activeFocusItem
  onFocusedChanged: {
    // a field let go of the keys: the window takes them back
    if (visible && !inside(focused))
      Qt.callLater(() => { if (win.visible && !win.inside(win.focused)) root.forceActiveFocus(); });
    flick.reveal(focused);
  }

  property real shown: 0
  SequentialAnimation {
    id: enter
    // after niri's window-open scale
    PauseAnimation { duration: 280 }
    NumberAnimation { target: win; property: "shown"; from: 0; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }
  }

  component Label: Text {
    color: Theme.ui.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    font.weight: Font.Medium
    elide: Text.ElideRight
  }

  Item {
    id: root
    anchors.fill: parent
    opacity: win.shown
    focus: true
    Keys.onEscapePressed: Settings.open = false
    // a click on empty space takes the focus out of a field
    MouseArea {
      anchors.fill: parent
      onPressed: root.forceActiveFocus()
    }
    // "/" goes to the search
    Keys.onPressed: e => {
      if (e.text === "/") {
        search.focusIn();
        e.accepted = true;
      } else
        keys(e);
    }
    function keys(e) {
      if (e.key === Qt.Key_Up || e.key === Qt.Key_K) {
        win.sel = Math.max(0, win.sel - 1);
        e.accepted = true;
      } else if (e.key === Qt.Key_Down || e.key === Qt.Key_J) {
        win.sel = Math.min(win.sections.length - 1, win.sel + 1);
        e.accepted = true;
      } else if (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp) {
        flick.page(e.key === Qt.Key_PageDown ? 1 : -1);
        e.accepted = true;
      }
    }

    // sidebar
    Item {
      id: side
      x: 14
      y: 14
      width: 230
      height: parent.height - 28

      Label {
        x: 14
        y: 10
        text: "Settings"
        font.pixelSize: Theme.fontTitle
        font.weight: Font.DemiBold
      }

      // active pill, slides between rows
      Field {
        id: search
        x: 0
        y: 50
        width: side.width
        placeholder: "Search"
        height: 36
        tabStop: false
        saveOnBlur: false
        arrows: win.hits.length > 0
        onEditedChanged: win.query = edited
        onUp: win.hit = Math.max(0, win.hit - 1)
        onDown: win.hit = Math.min(win.hits.length - 1, win.hit + 1)
        onAccepted: win.choose(win.hits[win.hit])
      }

      // results replace the sections while searching: one out, then the other in
      property real swapT: win.query.trim() ? 1 : 0
      Behavior on swapT { NumberAnimation { duration: 2 * Theme.fast } }
      Item {
        id: found
        y: list.y
        width: side.width
        height: side.height - y
        opacity: Math.max(0, 2 * side.swapT - 1)
        visible: opacity > 0
        ListView {
          id: hitList
          width: parent.width
          height: contentHeight
          interactive: false
          spacing: 4
          // rows that stay are kept: only new ones come in
          model: ScriptModel { values: win.hits }
          remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }
            NumberAnimation { property: "scale"; to: Settings.reduced ? 1 : 0.96; duration: Theme.fast; easing.type: Easing.OutCubic }
          }
          displaced: Transition {
            NumberAnimation { properties: "y"; duration: Settings.reduced ? 0 : Theme.base; easing.type: Easing.OutCubic }
          }
          move: displaced
          delegate: Item {
            id: hitRow
            required property var modelData
            required property int index
            width: hitList.width
            height: 44
            // new rows come in, in a short cascade; reduced motion: only the fade
            property real born: 0
            opacity: born
            scale: Settings.reduced ? 1 : 0.96 + 0.04 * born
            // started once the index is known
            Component.onCompleted: bornAnim.start()
            SequentialAnimation {
              id: bornAnim
              PauseAnimation { duration: Settings.reduced ? 0 : Math.max(0, Math.min(hitRow.index, 6)) * Theme.cascade }
              NumberAnimation { target: hitRow; property: "born"; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }
            }
            Rectangle {
              anchors.fill: parent
              radius: 12
              color: Theme.ui.dim
              opacity: win.hit === hitRow.index ? 1 : 0
              Behavior on opacity { NumberAnimation { duration: Theme.fast } }
            }
            Hover { color: Theme.ui.hover; radius: 12; on: hitArea.containsMouse && win.hit !== hitRow.index }
            Column {
              x: 14
              width: parent.width - 28
              anchors.verticalCenter: parent.verticalCenter
              Label { width: parent.width; text: hitRow.modelData.t }
              Label { width: parent.width; text: win.sections[win.at(hitRow.modelData.p)].name; color: Theme.ui.muted; font.pixelSize: Theme.fontLabel }
            }
            MouseArea {
              id: hitArea
              anchors.fill: parent
              enabled: !!win.query.trim()
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: win.choose(hitRow.modelData)
            }
          }
        }
        Label {
          id: nothing
          x: 14
          opacity: win.query.trim() && win.hits.length === 0 ? 1 : 0
          // in once the last row is out
          Behavior on opacity { SequentialAnimation {
            PauseAnimation { duration: nothing.opacity < 0.5 ? Theme.fast : 0 }
            NumberAnimation { duration: Theme.fast }
          } }
          height: 44
          verticalAlignment: Text.AlignVCenter
          text: "Nothing found"
          color: Theme.ui.muted
        }
      }

      Rectangle {
        id: pill
        y: list.y + win.sel * (list.rowH + list.spacing)
        property real dip: 1
        opacity: list.opacity * dip
        width: side.width
        height: list.rowH
        radius: 12
        color: Theme.ui.dim
        // reduced motion: out, across, in
        Behavior on y { SequentialAnimation {
          NumberAnimation { target: pill; property: "dip"; to: Settings.reduced ? 0 : 1; duration: Settings.reduced ? Theme.fast / 2 : 0 }
          NumberAnimation { duration: Settings.reduced ? 0 : Theme.base; easing.type: Easing.OutCubic }
          NumberAnimation { target: pill; property: "dip"; to: 1; duration: Settings.reduced ? Theme.fast / 2 : 0 }
        } }
      }

      Column {
        id: list
        readonly property int rowH: 44
        y: 96
        width: side.width
        opacity: Math.max(0, 1 - 2 * side.swapT)
        visible: opacity > 0
        spacing: 4
        Repeater {
          model: win.sections
          Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool active: win.sel === index
            width: list.width
            height: list.rowH
            Hover { color: Theme.ui.hover; radius: 12; on: rowArea.containsMouse && !row.active }
            Rectangle {
              x: 8
              anchors.verticalCenter: parent.verticalCenter
              width: 28
              height: 28
              radius: 14
              color: row.active ? Qt.alpha(Theme.ui.accent, 0.18) : Theme.ui.dim
              Behavior on color { ColorAnimation { duration: Theme.fast } }
              Glyph {
                visible: row.modelData.icon !== "wifi"
                anchors.centerIn: parent
                scale: 0.8
                name: row.modelData.icon
                on: row.modelData.icon === "bluetooth"
                color: row.active ? Theme.ui.accent : Theme.ui.fg
                Behavior on color { ColorAnimation { duration: Theme.fast } }
              }
              WifiIcon {
                visible: row.modelData.icon === "wifi"
                anchors.centerIn: parent
                scale: 0.8
                signal: 100
                tint: row.active ? Theme.ui.accent : Theme.ui.fg
              }
            }
            Label {
              x: 46
              width: parent.width - 56
              anchors.verticalCenter: parent.verticalCenter
              text: row.modelData.name
              color: row.active ? Theme.ui.fg : Theme.ui.muted
              Behavior on color { ColorAnimation { duration: Theme.fast } }
            }
            MouseArea {
              id: rowArea
              anchors.fill: parent
              enabled: !win.query.trim()
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: win.sel = row.index
            }
          }
        }
      }
      // wheel moves through the sections
      WheelHandler {
        enabled: !win.query.trim()
        acceptedDevices: PointerDevice.Mouse
        onWheel: e => {
          if (e.angleDelta.y !== 0)
            win.sel = Math.max(0, Math.min(win.sections.length - 1, win.sel + (e.angleDelta.y < 0 ? 1 : -1)));
        }
      }
    }

    // page: fades out, swaps, fades in; never moves
    Item {
      id: pageArea
      readonly property var s: win.sections[Math.min(win.page, win.sections.length - 1)]
      x: side.x + side.width + 14
      y: 14
      width: parent.width - x - 14
      height: parent.height - 28

      SequentialAnimation {
        id: swap
        NumberAnimation { target: pageArea; property: "opacity"; to: 0; duration: Theme.fast; easing.type: Easing.InCubic }
        ScriptAction { script: { win.page = win.sel; flick.contentY = 0; win.findTarget(); } }
        NumberAnimation { target: pageArea; property: "opacity"; to: 1; duration: Theme.fast; easing.type: Easing.OutCubic }
      }

      Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: content.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        // keyboard focus below the fold: scroll to it
        NumberAnimation { id: scroll; target: flick; property: "contentY"; duration: Theme.morph; easing.type: Easing.OutCubic }
        onMovementStarted: scroll.stop()
        function page(d) {
          scroll.to = Math.max(0, Math.min(contentHeight - height, (scroll.running ? scroll.to : contentY) + d * (height - 60)));
          scroll.restart();
        }
        function reveal(item) {
          let p0 = item;
          while (p0 && p0 !== content && p0 !== reset)
            p0 = p0.parent;
          if (!p0)
            return;
          const p = item.mapToItem(content, 0, 0);
          const top = p.y - 24, bottom = p.y + item.height + 24;
          let y = contentY;
          if (top < contentY)
            y = top;
          else if (bottom > contentY + height)
            y = bottom - height;
          y = Math.max(0, Math.min(contentHeight - height, y));
          if (Math.abs(y - contentY) > 1) {
            scroll.to = y;
            scroll.restart();
          }
        }
      Column {
        id: content
        width: flick.width
        spacing: 14
        // empty space between the rows takes the focus out of a field
        TapHandler { onTapped: root.forceActiveFocus() }

      // header card
      Rectangle {
        id: card
        width: parent.width
        height: 168
        radius: 24
        color: "transparent"
        border.width: 1
        border.color: Theme.ui.dim

        Rectangle {
          id: big
          anchors.horizontalCenter: parent.horizontalCenter
          y: 24
          width: 56
          height: 56
          radius: 28
          color: Qt.alpha(Theme.ui.accent, 0.14)
          Glyph {
            visible: pageArea.s.icon !== "wifi"
            anchors.centerIn: parent
            scale: 1.3
            name: pageArea.s.icon
            on: pageArea.s.icon === "bluetooth"
            color: Theme.ui.accent
          }
          WifiIcon {
            visible: pageArea.s.icon === "wifi"
            anchors.centerIn: parent
            scale: 1.3
            signal: 100
            tint: Theme.ui.accent
          }
        }
        Label {
          id: title
          anchors.horizontalCenter: parent.horizontalCenter
          y: big.y + big.height + 14
          text: pageArea.s.name
          font.pixelSize: Theme.fontTitle
          font.weight: Font.DemiBold
        }
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          y: title.y + title.height + 4
          width: Math.min(implicitWidth, parent.width - 40)
          text: pageArea.s.sub
          color: Theme.ui.muted
        }
      }

      // reset's place; it comes last in the Tab order
      Item {
        id: resetSlot
        visible: reset.visible
        width: parent.width
        height: reset.height
      }
      // the section's rows
      Loader {
        id: rows
        width: parent.width
        source: pageArea.s.file
        // pages start fresh on each open: no half-typed password or search left running
        active: win.visible
        onLoaded: { win.takeCity(); win.findTarget(); }
      }
      Item { width: 1; height: 2 }
      }

      // reset: hold to confirm
      Item {
        id: reset
        visible: pageArea.s.keys.length > 0
        x: content.width - width
        y: resetSlot.y
        width: resetText.implicitWidth + 32
        height: 34
        activeFocusOnTab: visible
        property bool held: false
        readonly property bool lit: resetArea.containsMouse || activeFocus
        property real how: lit ? 1 : 0
        Behavior on how { NumberAnimation { duration: Theme.base; easing.type: Easing.InOutCubic } }
        property real p: 0
        onHeldChanged: held ? (empty.stop(), fill.restart()) : (fill.stop(), empty.restart())
        NumberAnimation { id: fill; target: reset; property: "p"; to: 1; duration: Theme.hold; onFinished: if (reset.held && reset.visible && win.visible && win.page === win.sel) { Settings.reset(pageArea.s.keys); reset.held = false; } }
        NumberAnimation { id: empty; target: reset; property: "p"; to: 0; duration: Theme.fast; easing.type: Easing.OutCubic }
        Keys.onPressed: e => {
          if (!e.isAutoRepeat && (e.key === Qt.Key_Space || e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) {
            held = true;
            e.accepted = true;
          }
        }
        Keys.onReleased: e => {
          if (!e.isAutoRepeat && (e.key === Qt.Key_Space || e.key === Qt.Key_Return || e.key === Qt.Key_Enter))
            held = false;
        }
        onActiveFocusChanged: if (!activeFocus) held = false
        // Shortcuts and About have none: focus goes back to the window
        onVisibleChanged: if (!visible) {
          held = false;
          if (activeFocus)
            root.forceActiveFocus();
        }

        Rectangle {
          id: resetBox
          anchors.fill: parent
          radius: height / 2
          color: "transparent"
          border.width: 1
          border.color: reset.lit || reset.p > 0 ? Qt.alpha(Theme.ui.accent, 0.6) : Theme.ui.dim
          Behavior on border.color { ColorAnimation { duration: Theme.fast } }
          // progress: a rounded fill grows from the left, inside the pill
          Rectangle {
            width: parent.height + (parent.width - parent.height) * reset.p
            height: parent.height
            radius: height / 2
            opacity: Math.min(1, reset.p * 4)
            color: Qt.alpha(Theme.ui.accent, 0.18)
          }
        }
        Label {
          id: resetText
          anchors.centerIn: parent
          // hover: says how
          text: "Reset to default"
          opacity: Math.max(0, 1 - 2 * reset.how)
          color: Theme.ui.fg
          // out upward, the hint comes up from below; reduced motion: only the fade
          transform: Translate { y: Settings.reduced ? 0 : -8 * Math.min(1, 2 * reset.how) }
        }
        Label {
          anchors.centerIn: parent
          text: "Hold to reset"
          opacity: Math.max(0, 2 * reset.how - 1)
          color: Theme.ui.accent
          transform: Translate { y: Settings.reduced ? 0 : 8 * Math.min(1, 2 - 2 * reset.how) }
        }
        MouseArea {
          id: resetArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onPressed: reset.held = true
          onReleased: reset.held = false
          onCanceled: reset.held = false
          // dragged off: no reset
          onContainsMouseChanged: if (!containsMouse && pressed) reset.held = false
        }
      }
      }

      // edges fade while there's more to scroll
      Repeater {
        model: 2
        Rectangle {
          required property int index
          readonly property bool head: index === 0
          z: 2
          width: flick.width
          height: 24
          y: head ? 0 : flick.height - height
          opacity: (head ? flick.contentY > 1 : !flick.atYEnd && flick.contentHeight > flick.height) ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: Theme.fast } }
          gradient: Gradient {
            GradientStop { position: 0; color: head ? Theme.ui.base : "transparent" }
            GradientStop { position: 1; color: head ? "transparent" : Theme.ui.base }
          }
        }
      }
    }
  }
}
