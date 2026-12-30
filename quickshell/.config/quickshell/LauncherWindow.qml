import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: win

  readonly property var mode: Launcher.modes[Launcher.mode]
  readonly property int rowHeight: 58
  readonly property int maxRows: 7
  // all apps grid
  readonly property int cols: 5
  readonly property int cellH: 100
  readonly property int gridRows: 4

  property real shown: Launcher.open ? 1 : 0
  Behavior on shown { NumberAnimation { duration: Math.round(180 * Settings.speed); easing.type: Easing.OutCubic } }
  onShownChanged: {
    if (shown === 0) {
      Launcher.gridOpen = false;
      Launcher.mode = "apps";
      input.text = "";
    }
  }

  readonly property int inputW: 680
  readonly property int inputH: 64
  // clipboard: same launcher, one compact list
  readonly property bool clipping: Launcher.mode === "clip"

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

    // shadows: drawn from the shapes, no layer to redraw each frame
    RectangularShadow {
      x: pill.x
      y: pill.y
      width: pill.width
      height: pill.height
      radius: pill.radius
      offset: Qt.vector2d(0, 2)
      blur: 26
      color: Theme.shadow
      // times the box's own fade: it never shows through the fading panel
      opacity: win.shown
    }
    RectangularShadow {
      visible: list.visible
      x: list.x
      y: list.y
      width: list.width
      height: list.height
      radius: list.radius
      offset: Qt.vector2d(0, 2)
      blur: 26
      color: Theme.shadow
      // times the box's own fade: it never shows through the fading panel
      opacity: win.shown
    }

    // input
    Rectangle {
      id: pill
      x: 20
      y: 20
      width: win.inputW
      height: win.inputH
      radius: height / 2
      color: Theme.ui.base

      MouseArea { anchors.fill: parent }

      Item {
        id: lead
        x: 22
        width: mag.width + chip.width
        height: 34
        anchors.verticalCenter: parent.verticalCenter

        property real t: Launcher.mode !== "apps" ? 1 : 0
        Behavior on t { NumberAnimation { duration: Math.round(120 * Settings.speed); easing.type: Easing.OutCubic } }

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
            pal: Theme.ui
            anchors.verticalCenter: parent.verticalCenter
            mode: "apps"
            color: Theme.ui.occupied
            opacity: 1 - lead.t
            scale: 1.25
            x: 2
          }
        }

        // chip
        Rectangle {
          id: chip
          x: mag.width
          width: 34 * lead.t
          height: parent.height
          // round, concentric with the capsule input
          radius: height / 2
          color: Qt.alpha(lead.chipInfo.color, 0.16)
          opacity: lead.t
          visible: lead.t > 0

          ModeIcon {
            pal: Theme.ui
            anchors.centerIn: parent
            scale: 1.1 * (0.8 + 0.2 * lead.t)
            mode: lead.chipMode
            color: lead.chipInfo.color
          }
        }
      }

      // all apps: shown on an empty search
      Rectangle {
        id: gridBtn
        readonly property bool shown: Launcher.mode === "apps" && !input.text
        anchors.right: parent.right
        anchors.rightMargin: 15
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: height / 2
        color: Launcher.gridOpen ? Qt.alpha(win.mode.color, 0.16) : gridArea.containsMouse ? Theme.ui.hover : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        opacity: shown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        ModeIcon {
          pal: Theme.ui
          anchors.centerIn: parent
          mode: "grid"
          color: Launcher.gridOpen ? win.mode.color : Theme.ui.occupied
        }
        MouseArea {
          id: gridArea
          anchors.fill: parent
          enabled: gridBtn.shown
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: Launcher.toggleGrid()
        }
      }

      TextInput {
        id: input
        x: lead.x + lead.width + 12
        width: (gridBtn.shown ? gridBtn.x - 10 : pill.width - 24) - x
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.ui.fg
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

        // placeholder: the old hint fades out, the new one in, with the mode icon
        Repeater {
          model: Object.keys(Launcher.modes)
          Text {
            required property string modelData
            anchors.verticalCenter: parent.verticalCenter
            // typing hides it at once; only a mode change fades it
            opacity: Launcher.mode === modelData ? 1 : 0
            visible: !input.text && opacity > 0
            Behavior on opacity { NumberAnimation { duration: Theme.quick } }
            text: Launcher.modes[modelData].hint
            color: Theme.ui.occupied
            font: input.font
          }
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
          // all apps: letters fall through to the search, which closes the grid
          if (Launcher.gridOpen) {
            if (e.key === Qt.Key_Tab || e.key === Qt.Key_Escape || (e.key === Qt.Key_Backspace && !text))
              Launcher.gridOpen = false;
            else if (e.key === Qt.Key_Left)
              Launcher.gridMove(-1, 0, win.cols);
            else if (e.key === Qt.Key_Right)
              Launcher.gridMove(1, 0, win.cols);
            else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_K))
              Launcher.gridMove(0, -1, win.cols);
            else if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_J))
              Launcher.gridMove(0, 1, win.cols);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)
              Launcher.activate();
            else if (ctrl && e.key === Qt.Key_H)
              Launcher.hide(Launcher.allApps[Launcher.gridSel]?.id);
            else
              return;
            e.accepted = true;
            return;
          }
          if (e.key === Qt.Key_Tab && Launcher.mode === "apps" && !text) {
            Launcher.toggleGrid();
            e.accepted = true;
            return;
          }
          if (e.key === Qt.Key_Escape) {
            Launcher.close();
          } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            Launcher.activate(undefined, e.modifiers & Qt.ShiftModifier);
          } else if (out.visible && (e.key === Qt.Key_Down || e.key === Qt.Key_Up || e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp || (ctrl && (e.key === Qt.Key_J || e.key === Qt.Key_K)))) {
            // run output: lines, PageUp/PageDown a page
            const page = e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp;
            const down = e.key === Qt.Key_Down || e.key === Qt.Key_PageDown || e.key === Qt.Key_J;
            out.by((down ? 1 : -1) * (page ? out.height - outText.font.pixelSize * 2 : outText.font.pixelSize * 3));
          } else if (e.key === Qt.Key_Down || (ctrl && e.key === Qt.Key_J)) {
            Launcher.move(1);
          } else if (e.key === Qt.Key_Up || (ctrl && e.key === Qt.Key_K)) {
            Launcher.move(-1);
          } else if (win.clipping && ((ctrl && e.key === Qt.Key_L) || (e.key === Qt.Key_Right && cursorPosition === text.length))) {
            // one key opens and closes the preview
            clips.preview(!clips.previewing);
          } else if (ctrl && e.key === Qt.Key_D && win.clipping) {
            if (e.modifiers & Qt.ShiftModifier)
              Launcher.clipWipe();
            else
              Launcher.clipDelete();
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
      // clipboard: grows once the list is read, no empty strip first
      height: Launcher.gridOpen ? (Launcher.allApps.length ? Math.min(Math.ceil(Launcher.allApps.length / win.cols), win.gridRows) * win.cellH : win.rowHeight) + 16
            : win.clipping ? (Launcher.results.length ? Math.min(clips.contentHeight, win.maxRows * win.rowHeight) + 16 : Launcher.clipsLoaded ? win.rowHeight + 16 : 0)
            : Launcher.runResult ? Math.min(outText.implicitHeight, win.maxRows * win.rowHeight) + 32
            : Launcher.results.length ? Math.min(Launcher.results.length, win.maxRows) * win.rowHeight + 16 : 0
      radius: 22
      color: Theme.ui.base
      visible: height > 0
      clip: true

      Behavior on height {
        enabled: win.shown === 1 && !Settings.reduced
        NumberAnimation { duration: Math.round(160 * Settings.speed); easing.type: Easing.OutCubic }
      }

      MouseArea { anchors.fill: parent }

      // command output
      Flickable {
        id: out
        visible: Launcher.runResult !== null && !win.clipping
        NumberAnimation { id: outScroll; target: out; property: "contentY"; duration: Settings.reduced ? 0 : Theme.fast; easing.type: Easing.OutCubic }
        onMovementStarted: outScroll.stop()
        function by(d) {
          outScroll.to = Math.max(0, Math.min(contentHeight - height, (outScroll.running ? outScroll.to : contentY) + d));
          outScroll.restart();
        }
        anchors.fill: parent
        anchors.margins: 16
        contentHeight: outText.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Text {
          id: outText
          width: parent.width
          text: Launcher.runResult?.text ?? ""
          color: Launcher.runResult?.code ? Theme.ui.danger : Theme.ui.fg
          wrapMode: Text.WrapAnywhere
          font.family: Theme.mono
          font.pixelSize: Theme.fontSize
        }
      }

      // frozen while it fades out, so it never shows clipboard rows; the mode is already set when results change
      Connections {
        target: Launcher
        Component.onCompleted: if (Launcher.mode !== "clip") view.model = Launcher.results
        function onResultsChanged() {
          if (Launcher.mode !== "clip")
            view.model = Launcher.results;
        }
      }
      Text {
        x: 24
        y: 8
        height: win.rowHeight
        verticalAlignment: Text.AlignVCenter
        text: "Every app is hidden: Settings, Launcher brings them back"
        color: Theme.ui.muted
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        opacity: Launcher.gridOpen && !Launcher.allApps.length ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
      }
      AppGrid {
        x: 8
        y: 8
        width: parent.width - 16
        cols: win.cols
        cellH: win.cellH
        rows: win.gridRows
        accent: win.mode.color
        outerRadius: list.radius
        opacity: Launcher.gridOpen ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
      }

      RowList {
        id: view
        opacity: win.clipping || Launcher.gridOpen ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        visible: Launcher.runResult === null && opacity > 0
        // its final height, not the growing panel's, so opening never scrolls it
        x: 8
        y: 8
        width: parent.width - 16
        height: Math.min(contentHeight, win.maxRows * win.rowHeight)
        rowH: win.rowHeight
        accent: win.mode.color
        outerRadius: list.radius
        currentIndex: Launcher.selected
        onHovered: index => Launcher.selected = index

        delegate: Item {
          id: row
          required property var modelData
          required property int index
          readonly property color kindColor: modelData.kind === "calc" ? Launcher.calcColor : modelData.kind === "clip" ? Launcher.modes.clip.color : win.mode.color
          width: view.width
          height: win.rowHeight

          MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: mouse => view.hover(row.index, area, mouse)
            onClicked: Launcher.activate(row.index)
          }

          // icon
          Item {
            id: icon
            x: 14
            width: 36
            height: 36
            anchors.verticalCenter: parent.verticalCenter

            readonly property string path: row.modelData.kind === "app" ? Quickshell.iconPath(row.modelData.icon, true) : ""

            Rectangle {
              anchors.fill: parent
              radius: 9
              color: row.modelData.kind === "app" ? Theme.ui.dim : Qt.alpha(row.kindColor, 0.14)

              Image {
                visible: icon.path !== ""
                anchors.centerIn: parent
                width: 22
                height: 22
                source: icon.path
                sourceSize: Qt.size(44, 44)
                smooth: true
                mipmap: true
              }

              ModeIcon {
                pal: Theme.ui
                visible: icon.path === ""
                anchors.centerIn: parent
                mode: row.modelData.kind === "app" ? "apps" : row.modelData.kind
                color: row.modelData.kind === "app" ? Theme.ui.occupied : row.kindColor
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
              color: Theme.ui.fg
              elide: Text.ElideRight
              font.family: Theme.font
              font.pixelSize: Theme.fontMedium
              font.weight: Font.DemiBold
            }
            Text {
              visible: text !== ""
              width: parent.width
              text: row.modelData.detail ?? ""
              color: Theme.ui.muted
              elide: Text.ElideMiddle
              font.family: Theme.font
              font.pixelSize: Theme.fontSize
            }
          }
        }
      }

      ClipPane {
        id: clips
        anchors.fill: parent
        rowH: win.rowHeight
        maxH: win.maxRows * win.rowHeight
        outerRadius: list.radius
        opacity: win.clipping ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        visible: opacity > 0
      }
    }
  }
}
