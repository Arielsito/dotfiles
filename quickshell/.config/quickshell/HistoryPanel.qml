import QtQuick
import Quickshell

Item {
  id: root

  readonly property int headerH: 58
  implicitWidth: 440
  implicitHeight: headerH + (Notifs.history.length ? Math.min(list.contentHeight, 420) : 52) + 14
  readonly property real maxHeight: headerH + 420 + 14

  focus: true
  Keys.onEscapePressed: Shell.close("history")

  // clear all: visible rows slide out, bottom first
  property bool clearing: false
  property var cleared: []
  property int firstRow: 0
  property int lastRow: 0

  function clearAll() {
    if (clearing)
      return;
    firstRow = Math.max(0, list.indexAt(10, list.contentY + 1));
    lastRow = list.indexAt(10, list.contentY + list.height - 1);
    if (lastRow < 0)
      lastRow = list.count - 1;
    cleared = Notifs.history.slice();
    clearing = true;
    done.interval = (lastRow - firstRow) * Theme.stagger + Theme.base + 20;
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
  BackButton {
    id: back
    mode: "history"
    x: 22
    // centered on the title's letters
    y: 10
  }
  Text {
    x: back.visible ? 22 + back.width + 12 : 22
    y: 18
    text: "Notifications"
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontLarge
    font.weight: Font.DemiBold
  }

  Rectangle {
    // clear all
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
      font.pixelSize: Theme.fontLabel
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
    font.pixelSize: Theme.fontSize
  }

  // expanded groups, by key
  property var expanded: ({})
  // closed: groups fold back
  onVisibleChanged: if (!visible) expanded = ({})
  // forget open groups under 2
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
    settle.interval = Theme.base + 50 + (Notifs.group(key)?.items.length ?? 1) * Theme.cascade;
    settle.restart();
  }

  // group resizing
  property bool resizing: false
  Timer {
    id: settle
    onTriggered: root.resizing = false
  }

  // edge spring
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
    // by key
    add: Transition {
      NumberAnimation { property: "enter"; from: 0; to: 1; duration: Theme.base; easing.type: Easing.OutCubic }
    }
    displaced: Transition {
      NumberAnimation { properties: "y"; duration: Theme.base; easing.type: Easing.OutCubic }
    }
    // jump to top: fade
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
      property bool reflow: false
      // enter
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
        PauseAnimation { duration: Math.max(0, root.lastRow - row.index) * Theme.stagger }
        NumberAnimation { target: row; property: "out"; to: 1; duration: Theme.base; easing.type: Easing.InCubic }
      }
      NumberAnimation { id: backAnim; target: row; property: "out"; to: 0; duration: Theme.base; easing.type: Easing.OutCubic }
      // the group's ×: slides out like clear all, then goes
      SequentialAnimation {
        id: groupOut
        NumberAnimation { target: row; property: "out"; to: 1; duration: Theme.base; easing.type: Easing.InCubic }
        ScriptAction { script: { for (const n of row.items.slice()) n.dismiss(); } }
      }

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
          // no pointer while hidden
          visible: t > 0
          clip: true
          transform: Translate { y: -8 * (1 - head.t) }

          Text {
            x: 14
            // stops before "Show less"
            width: parent.width - x - lessText.implicitWidth - 18 - 6 - 22 - 12 - 8
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
            text: row.items[0]?.appName ?? ""
            color: Theme.muted
            font.family: Theme.font
            font.pixelSize: Theme.fontLabel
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
              font.pixelSize: Theme.fontSmall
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
              enabled: !groupOut.running
              onClicked: groupOut.start()
            }
          }
        }

        // newest first; only the newest while collapsed
        Repeater {
          // by index
          model: ScriptModel { values: row.items.map((_, i) => i) }

          Item {
            id: slot
            required property int index
            readonly property bool shown: index === 0 || row.open
            // row cascade
            property real t: shown ? 1 : 0
            Behavior on t {
              SequentialAnimation {
                PauseAnimation { duration: Math.max(0, row.open ? slot.index - 1 : row.items.length - 1 - slot.index) * Theme.cascade }
                NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic }
              }
            }
            width: col.width
            height: card.implicitHeight * t * card.fold
            visible: t > 0
            clip: true

            NotifRow {
              id: card
              width: parent.width
              n: row.items[slot.index] ?? null
              count: slot.index === 0 && !row.open ? row.items.length : 0
              // collapsed: open only
              closable: count <= 1
              onClicked: count > 1 ? root.toggle(row.modelData) : Notifs.invoke(n)
              // x: slide out
              property real gone: 0
              property real fold: 1
              property var leaving: null
              instant: row.reflow
              function drop() {
                const old = leaving;
                leaving = null;
                const r = row;
                r.reflow = true;
                // later: not while the groups are updating
                Qt.callLater(() => {
                  old?.dismiss();
                  if (r)
                    r.reflow = false;
                });
              }
              // reused mid-slide
              onNChanged: {
                if (leaving && n !== leaving) {
                  goneAnim.stop();
                  drop();
                }
                leaving = null;
                gone = 0;
                fold = 1;
              }
              onClosing: {
                if (leaving || !n)
                  return;
                leaving = n;
                root.resizing = true;
                settle.interval = 2 * Theme.base + 100;
                settle.restart();
                goneAnim.start();
              }
              SequentialAnimation {
                id: goneAnim
                NumberAnimation { target: card; property: "gone"; to: 1; duration: Theme.base; easing.type: Easing.InCubic }
                // fold
                NumberAnimation { target: card; property: "fold"; to: 0; duration: Theme.base; easing.type: Easing.InOutCubic }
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
