import QtQuick
import Quickshell

Item {
  id: root

  readonly property int headerH: 58
  implicitWidth: 440
  implicitHeight: headerH + (Notifs.history.length ? Math.min(list.contentHeight, 420) : 52) + 14

  focus: true
  Keys.onEscapePressed: Shell.close("history")

  // clear all: visible rows slide out, bottom first
  property bool clearing: false
  property var cleared: []
  property int firstRow: 0
  property int lastRow: 0
  readonly property int stagger: 50

  function clearAll() {
    if (clearing)
      return;
    firstRow = Math.max(0, list.indexAt(10, list.contentY + 1));
    lastRow = list.indexAt(10, list.contentY + list.height - 1);
    if (lastRow < 0)
      lastRow = list.count - 1;
    cleared = Notifs.history.slice();
    clearing = true;
    done.interval = (lastRow - firstRow) * stagger + Theme.base + 20;
    done.restart();
  }

  Timer {
    id: done
    onTriggered: {
      Notifs.clear(root.cleared);
      root.cleared = [];
      root.clearing = false;
    }
  }

  // header
  Text {
    x: 22
    y: 18
    text: "Notifications"
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: 15
    font.weight: Font.DemiBold
  }

  Rectangle {
    // leaves with the last notification instead of vanishing
    opacity: Notifs.history.length > 0 ? 1 : 0
    scale: 0.9 + 0.1 * opacity
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
    anchors.right: parent.right
    // makes room for the badge only while it shows
    anchors.rightMargin: Notifs.unseen ? 42 : 22
    Behavior on anchors.rightMargin { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
    y: 14
    width: clearText.implicitWidth + 20
    height: 26
    radius: 13
    color: Qt.alpha(Theme.fg, clearArea.containsMouse ? 0.14 : 0.07)
    Behavior on color { ColorAnimation { duration: Theme.quick } }

    Text {
      id: clearText
      anchors.centerIn: parent
      text: "Clear all"
      color: clearArea.containsMouse ? Theme.fg : Theme.muted
      font.family: Theme.font
      font.pixelSize: 12
      font.weight: Font.DemiBold
    }

    MouseArea {
      id: clearArea
      anchors.fill: parent
      hoverEnabled: true
      enabled: Notifs.history.length > 0 && !root.clearing
      onClicked: root.clearAll()
    }
  }

  Text {
    opacity: Notifs.history.length === 0 ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.headerH + 14
    text: "No notifications"
    color: Theme.occupied
    font.family: Theme.font
    font.pixelSize: 13
  }

  // expanded groups, by key
  property var expanded: ({})
  // a group that drops under 2 forgets it was open, so refilling it starts collapsed
  Connections {
    target: Notifs
    function onGroupsChanged() {
      const keep = {};
      for (const g of Notifs.groups)
        if (g.items.length > 1 && root.expanded[g.key])
          keep[g.key] = true;
      if (Object.keys(keep).length !== Object.keys(root.expanded).filter(k => root.expanded[k]).length)
        root.expanded = keep;
    }
  }
  function toggle(key) {
    const e = Object.assign({}, expanded);
    e[key] = !e[key];
    expanded = e;
    resizing = true;
    settle.interval = Theme.base + 50 + (Notifs.group(key)?.items.length ?? 1) * cascade;
    settle.restart();
  }

  // a group opening or closing animates the list itself: the island follows it as is
  property bool resizing: false
  readonly property int cascade: 40
  Timer {
    id: settle
    onTriggered: root.resizing = false
  }

  // spring at the edges: the rows slide past the end and settle back
  property real kick: 0
  SequentialAnimation {
    id: kickAnim
    property real dir: 1
    NumberAnimation { target: root; property: "kick"; to: kickAnim.dir; duration: Theme.quick; easing.type: Easing.OutQuad }
    NumberAnimation { target: root; property: "kick"; to: 0; duration: Theme.rebound; easing.type: Easing.OutCubic }
  }
  function bump(dir) {
    if (kickAnim.running)
      return;
    kickAnim.dir = dir;
    kickAnim.restart();
  }

  ListView {
    id: list
    x: 10
    y: root.headerH
    width: parent.width - 20
    height: parent.height - y - 14
    clip: true
    spacing: 2
    boundsBehavior: Flickable.DragAndOvershootBounds
    rebound: Transition {
      NumberAnimation { properties: "x,y"; duration: Theme.rebound; easing.type: Easing.OutCubic }
    }
    // by key, so a group keeps its delegate (and its expanded state) as it changes
    add: Transition {
      NumberAnimation { property: "enter"; from: 0; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }
    }
    displaced: Transition {
      NumberAnimation { properties: "y"; duration: Theme.base; easing.type: Easing.OutCubic }
    }
    // a group jumping to the top fades in there instead of sliding over the others
    move: Transition {
      NumberAnimation { property: "enter"; from: 0; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }
    }

    model: ScriptModel {
      values: Notifs.groups.map(g => g.key)
    }

    Translate {
      id: shift
      y: root.kick * 28
    }
    Component.onCompleted: contentItem.transform = [shift]

    WheelHandler {
      target: null
      blocking: false
      onWheel: e => {
        if (e.angleDelta.y > 0 && list.atYBeginning)
          root.bump(1);
        else if (e.angleDelta.y < 0 && list.atYEnd)
          root.bump(-1);
      }
    }

    delegate: Item {
      id: row
      required property var modelData
      required property int index
      readonly property var items: Notifs.group(modelData)?.items ?? []
      readonly property bool open: items.length > 1 && root.expanded[modelData] === true
      width: ListView.view.width
      height: col.height

      property real out: 0
      // a new group fades and drops in (ListView add transition)
      property real enter: 1
      opacity: (1 - out) * enter
      transform: [
        Translate { x: row.out * 80 },
        Translate { y: -12 * (1 - row.enter) }
      ]

      // clear slide
      Connections {
        target: root
        function onClearingChanged() {
          clearAnim.stop();
          backAnim.stop();
          if (root.clearing)
            clearAnim.start();
          else if (row.out > 0)
            backAnim.start();
        }
      }
      SequentialAnimation {
        id: clearAnim
        PauseAnimation { duration: Math.max(0, root.lastRow - row.index) * root.stagger }
        NumberAnimation { target: row; property: "out"; to: 1; duration: Theme.base; easing.type: Easing.InCubic }
      }
      NumberAnimation { id: backAnim; target: row; property: "out"; to: 0; duration: Theme.base; easing.type: Easing.OutCubic }

      Column {
        id: col
        width: parent.width

        // group header, only when expanded
        Item {
          width: parent.width
          id: head
          property real t: row.open ? 1 : 0
          Behavior on t { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
          height: 32 * t
          opacity: t
          // an invisible header would still catch the pointer over the row's title
          visible: t > 0
          clip: true
          transform: Translate { y: -8 * (1 - head.t) }

          Text {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: row.items[0]?.appName ?? ""
            color: Theme.muted
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
          }

          Rectangle {
            anchors.right: groupClose.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            width: lessText.implicitWidth + 18
            height: 22
            radius: 11
            color: Qt.alpha(Theme.fg, lessArea.containsMouse ? 0.14 : 0.07)
            Behavior on color { ColorAnimation { duration: Theme.quick } }

            Text {
              id: lessText
              anchors.centerIn: parent
              text: "Show less"
              color: lessArea.containsMouse ? Theme.fg : Theme.muted
              font.family: Theme.font
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            MouseArea {
              id: lessArea
              anchors.fill: parent
              hoverEnabled: true
              onClicked: root.toggle(row.modelData)
            }
          }

          // clears the whole group
          Rectangle {
            id: groupClose
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            radius: 11
            color: Qt.alpha(Theme.fg, groupX.containsMouse ? 0.14 : 0.07)
            Behavior on color { ColorAnimation { duration: Theme.quick } }

            XMark { anchors.centerIn: parent }

            MouseArea {
              id: groupX
              anchors.fill: parent
              hoverEnabled: true
              onClicked: {
                for (const n of row.items.slice())
                  n.dismiss();
              }
            }
          }
        }

        // newest first; only the newest while collapsed
        Repeater {
          // indices, not a count: existing rows survive a new arrival, so the head can cross-fade
          model: ScriptModel { values: row.items.map((_, i) => i) }

          Item {
            id: slot
            required property int index
            readonly property bool shown: index === 0 || row.open
            // one value drives height, fade, slide and scale; rows cascade in, and out in reverse
            property real t: shown ? 1 : 0
            Behavior on t {
              SequentialAnimation {
                PauseAnimation { duration: Math.max(0, row.open ? slot.index - 1 : row.items.length - 1 - slot.index) * root.cascade }
                NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
              }
            }
            width: col.width
            height: card.implicitHeight * t
            visible: t > 0
            clip: true

            NotifRow {
              id: card
              width: parent.width
              n: row.items[slot.index] ?? null
              count: slot.index === 0 && !row.open ? row.items.length : 0
              // a collapsed group can only be opened; dismiss lives in the open group
              closable: count <= 1
              onClicked: count > 1 ? root.toggle(row.modelData) : Notifs.invoke(n)
              // x: slides out to the right like clear all, then dismisses
              property real gone: 0
              property var leaving: null
              function drop() {
                const old = leaving;
                leaving = null;
                // later: not while the groups are updating
                Qt.callLater(() => old?.dismiss());
              }
              // reused mid-slide
              onNChanged: {
                if (leaving && n !== leaving) {
                  goneAnim.stop();
                  drop();
                }
                leaving = null;
                gone = 0;
              }
              onClosing: {
                if (leaving || !n)
                  return;
                leaving = n;
                goneAnim.start();
              }
              SequentialAnimation {
                id: goneAnim
                NumberAnimation { target: card; property: "gone"; to: 1; duration: Theme.base; easing.type: Easing.InCubic }
                ScriptAction { script: card.drop() }
              }
              opacity: slot.t * (1 - gone)
              transform: [
                Translate { x: card.gone * 80 },
                Translate { y: -10 * (1 - slot.t) },
                Scale { origin.x: card.width / 2; xScale: 0.96 + 0.04 * slot.t; yScale: xScale }
              ]
            }
          }
        }

        // space that marks where an expanded group ends
        Item {
          width: parent.width
          height: row.open ? 10 : 0
          Behavior on height { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
        }
      }
    }
  }
}
