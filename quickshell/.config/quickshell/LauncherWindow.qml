import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: win

  readonly property var mode: Launcher.modes[Launcher.mode]
  readonly property int rowHeight: 58
  readonly property int maxRows: 7

  property real shown: Launcher.open ? 1 : 0
  Behavior on shown { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
  onShownChanged: {
    if (shown === 0) {
      Launcher.mode = "apps";
      input.text = "";
    }
  }

  readonly property int inputW: 680
  readonly property int inputH: 64

  screen: Quickshell.screens.find(s => s.name === Launcher.output) ?? Quickshell.screens[0]
  visible: Launcher.open || shown > 0
  anchors { top: true; bottom: true; left: true; right: true }
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "launcher"
  WlrLayershell.keyboardFocus: Launcher.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  Connections {
    target: Launcher
    function onOpenChanged() {
      if (Launcher.open) {
        input.text = "";
        input.forceActiveFocus();
      }
    }
    function onQueryChanged() {
      if (input.text !== Launcher.query)
        input.text = Launcher.query;
    }
  }

  MouseArea {
    anchors.fill: parent
    onClicked: Launcher.close()
  }

  Item {
    id: box
    width: win.inputW + 40
    height: list.y + list.height + 30
    x: Math.round((parent.width - width) / 2)
    y: Math.round(parent.height * 0.28) - 20
    opacity: win.shown
    scale: 0.96 + 0.04 * win.shown
    transformOrigin: Item.Top

    layer.enabled: true
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: Theme.shadow
      shadowBlur: 0.8
      shadowVerticalOffset: 2
    }

    // input
    Rectangle {
      id: pill
      x: 20
      y: 20
      width: win.inputW
      height: win.inputH
      radius: height / 2
      color: Theme.bg

      MouseArea { anchors.fill: parent }

      Item {
        id: lead
        x: 22
        width: mag.width + chip.width
        height: 34
        anchors.verticalCenter: parent.verticalCenter

        property real t: Launcher.mode !== "apps" ? 1 : 0
        Behavior on t { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        property string chipMode: "run"
        readonly property var chipInfo: Launcher.modes[chipMode]
        Connections {
          target: Launcher
          function onModeChanged() {
            if (Launcher.mode !== "apps")
              lead.chipMode = Launcher.mode;
          }
        }

        // magnifier
        Item {
          id: mag
          width: 20 * (1 - lead.t)
          height: parent.height
          clip: true
          ModeIcon {
            anchors.verticalCenter: parent.verticalCenter
            mode: "apps"
            color: Theme.occupied
            opacity: 1 - lead.t
            scale: 1.25
            x: 2
          }
        }

        // chip
        Rectangle {
          id: chip
          x: mag.width
          width: (chipRow.width + 24) * lead.t
          height: parent.height
          radius: height / 2
          color: Qt.alpha(lead.chipInfo.color, 0.16)
          opacity: lead.t
          visible: lead.t > 0
          clip: true

          Row {
            id: chipRow
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7
            scale: 0.8 + 0.2 * lead.t
            ModeIcon {
              anchors.verticalCenter: parent.verticalCenter
              mode: lead.chipMode
              color: lead.chipInfo.color
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: lead.chipInfo.name
              color: lead.chipInfo.color
              font.family: Theme.font
              font.pixelSize: 15
              font.weight: Font.DemiBold
            }
          }
        }
      }

      TextInput {
        id: input
        x: lead.x + lead.width + 12
        width: pill.width - x - 24
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.fg
        selectionColor: Qt.alpha(win.mode.color, 0.35)
        cursorDelegate: Rectangle {
          width: 2
          radius: 1
          color: win.mode.color
          visible: input.cursorVisible
        }
        font.family: Theme.font
        font.pixelSize: 20
        clip: true

        Text {
          visible: !input.text
          anchors.verticalCenter: parent.verticalCenter
          text: win.mode.hint
          color: Theme.occupied
          font: input.font
        }

        onTextChanged: {
          if (Launcher.mode === "apps" && text.length > 0) {
            for (const k in Launcher.modes) {
              if (k !== "apps" && text[0] === Launcher.modes[k].prefix) {
                Launcher.mode = k;
                text = text.slice(1);
                return;
              }
            }
          }
          Launcher.query = text;
          Launcher.selected = 0;
        }

        Keys.onPressed: e => {
          const ctrl = e.modifiers & Qt.ControlModifier;
          if (e.key === Qt.Key_Escape) {
            Launcher.close();
          } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            Launcher.activate(undefined, e.modifiers & Qt.ShiftModifier);
          } else if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_J)) {
            Launcher.move(1);
          } else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_K)) {
            Launcher.move(-1);
          } else if (e.key === Qt.Key_Backspace && !text && Launcher.mode !== "apps") {
            Launcher.mode = "apps";
            Launcher.query = "";
          } else {
            return;
          }
          e.accepted = true;
        }
      }
    }

    // results
    Rectangle {
      id: list
      x: 20
      y: pill.y + pill.height + 10
      width: win.inputW
      height: Launcher.runResult ? Math.min(outText.implicitHeight, win.maxRows * win.rowHeight) + 32
            : Launcher.results.length ? Math.min(Launcher.results.length, win.maxRows) * win.rowHeight + 16 : 0
      radius: 22
      color: Theme.bg
      visible: height > 0
      clip: true

      Behavior on height {
        enabled: win.shown === 1
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
      }

      MouseArea { anchors.fill: parent }

      // command output
      Flickable {
        visible: Launcher.runResult !== null
        anchors.fill: parent
        anchors.margins: 16
        contentHeight: outText.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Text {
          id: outText
          width: parent.width
          text: Launcher.runResult?.text ?? ""
          color: Launcher.runResult?.code ? Theme.danger : Theme.fg
          wrapMode: Text.WrapAnywhere
          font.family: "monospace"
          font.pixelSize: 13
        }
      }

      ListView {
        id: view
        visible: Launcher.runResult === null
        anchors.fill: parent
        anchors.margins: 8
        model: Launcher.results
        currentIndex: Launcher.selected
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 120
        highlight: Rectangle {
          radius: 14
          color: Qt.alpha(win.mode.color, 0.1)
        }

        delegate: Item {
          id: row
          required property var modelData
          required property int index
          width: view.width
          height: win.rowHeight

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: Launcher.selected = row.index
            onClicked: Launcher.activate(row.index)
          }

          // icon
          Item {
            id: icon
            x: 10
            width: 36
            height: 36
            anchors.verticalCenter: parent.verticalCenter

            readonly property string path: row.modelData.kind === "app" ? Quickshell.iconPath(row.modelData.icon, true) : ""

            Image {
              visible: icon.path !== ""
              anchors.fill: parent
              source: icon.path
              sourceSize: Qt.size(64, 64)
              smooth: true
              mipmap: true
            }

            Rectangle {
              visible: icon.path === ""
              anchors.fill: parent
              radius: 9
              color: row.modelData.kind === "app" ? Theme.dim : Qt.alpha(win.mode.color, 0.14)

              ModeIcon {
                anchors.centerIn: parent
                mode: row.modelData.kind === "file" ? "file" : row.modelData.kind === "app" ? "apps" : Launcher.mode
                color: row.modelData.kind === "app" ? Theme.occupied : win.mode.color
              }
            }
          }

          Column {
            x: icon.x + icon.width + 12
            width: row.width - x - 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
              width: parent.width
              text: row.modelData.name
              color: Theme.fg
              elide: Text.ElideRight
              font.family: Theme.font
              font.pixelSize: 14
              font.weight: Font.DemiBold
            }
            Text {
              visible: text !== ""
              width: parent.width
              text: row.modelData.detail ?? ""
              color: "#8b919c"
              elide: Text.ElideMiddle
              font.family: Theme.font
              font.pixelSize: 13
            }
          }
        }
      }
    }
  }
}
