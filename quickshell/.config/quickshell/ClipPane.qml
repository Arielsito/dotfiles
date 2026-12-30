import QtQuick
import Quickshell.Widgets

// clipboard: one list, the selected entry opens in place
Item {
  id: root
  property int rowH: 58
  property real maxH: 406
  property real outerRadius: 0
  readonly property real contentHeight: entries.contentHeight
  readonly property color tint: Launcher.modes.clip.color
  function codeLike(s) { const t = s.trim(); return /\n|[{};<>$|=`\\]|^\s*(sudo|git|cd|ls|cat|npm|pnpm|yay|pacman|ssh|cp|mv|rm|qs|niri)\b/.test(t); }

  // preview on demand; once on, it follows the keyboard after a short stop
  property bool previewing: false
  property int open: -1
  function preview(on) {
    previewing = on;
    settle.stop();
    open = on ? Launcher.selected : -1;
  }
  Timer {
    id: settle
    interval: 80
    onTriggered: if (root.previewing) root.open = Launcher.selected
  }
  Connections {
    target: Launcher
    enabled: root.visible
    function onSelectedChanged() {
      if (root.previewing && !entries.byMouse)
        settle.restart();
    }
    function onResultsChanged() {
      root.open = -1;
      if (root.previewing)
        settle.restart();
    }
  }
  // every launcher open starts closed
  onVisibleChanged: if (!visible) preview(false)

  // empty
  Text {
    anchors.centerIn: parent
    // only once the list is read, or it flashes while loading
    // "No matches" only for a search: an empty query lists every clip
    opacity: Launcher.mode === "clip" && Launcher.clipsLoaded && !Launcher.results.length && (Launcher.query || !Launcher.clips.length) ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.base } }
    text: Launcher.clips.length ? "No matches" : "Nothing copied yet"
    color: Theme.ui.muted
    font.family: Theme.font
    font.pixelSize: Theme.fontMedium
    font.weight: Font.Medium
  }

  RowList {
    id: entries
    // its final height, not the growing panel's, so opening never scrolls it
    x: 8
    y: 8
    width: parent.width - 16
    height: Math.min(contentHeight, root.maxH)
    rowH: root.rowH
    accent: root.tint
    outerRadius: root.outerRadius
    model: Launcher.mode === "clip" ? Launcher.results : []
    currentIndex: Launcher.selected
    // hover selects and closes the preview, it never opens one
    onHovered: index => {
      root.preview(false);
      Launcher.selected = index;
    }

    delegate: Item {
      id: row
      required property var modelData
      required property int index
      readonly property bool image: modelData.image
      readonly property bool isOpen: root.open === index
      // the decoded text stays while the row closes
      property string full: modelData.text
      Connections {
        target: Launcher
        function onClipTextChanged() {
          if (Launcher.clipText !== "" && Launcher.clipSel?.id === row.modelData.id)
            row.full = Launcher.clipText;
        }
      }
      // the big image stays loaded while the row closes
      property bool shown: false
      onIsOpenChanged: if (isOpen) shown = true
      readonly property bool mono: !image && root.codeLike(full)
      // "[[ binary data 142 KiB png 648x268 ]]"
      readonly property var dims: (modelData.text.match(/(\d+)x(\d+)/) ?? [0, 1, 1]).slice(1).map(Number)
      readonly property real imageH: dims[0] > 0 && dims[1] > 0 ? Math.min(160, Math.max(0, width - 32) * dims[1] / dims[0]) : 160
      // more than one line, or an image
      readonly property bool expandable: image || line.truncated || full.trim().includes("\n")
      readonly property real extra: image ? imageH + 4 : body.lineCount > 1 ? body.implicitHeight - line.implicitHeight : 0
      width: entries.width
      height: root.rowH + (isOpen ? extra : 0)
      // open and close on one curve
      Behavior on height {
        enabled: root.visible
        NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutCubic }
      }
      onHeightChanged: if (ListView.isCurrentItem) entries.ensure()
      clip: true
      Component.onCompleted: {
        if (image)
          Launcher.thumb(modelData.id);
        // decoded before this row was created
        else if (Launcher.clipText !== "" && Launcher.clipSel?.id === modelData.id)
          full = Launcher.clipText;
      }

      MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: mouse => entries.hover(row.index, area, mouse)
        onClicked: Launcher.activate(row.index)
      }

      // › toggles the preview, the rest of the row copies
      Glyph {
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: Math.round((root.rowH - height) / 2)
        name: "chevron"
        color: Theme.ui.muted
        rotation: row.isOpen ? 90 : 0
        Behavior on rotation {
          enabled: root.visible
          NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutCubic }
        }
        opacity: row.expandable && (row.ListView.isCurrentItem || area.containsMouse) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        MouseArea {
          anchors.fill: parent
          anchors.margins: -10
          enabled: parent.opacity > 0
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (row.isOpen) {
              root.preview(false);
            } else {
              Launcher.selected = row.index;
              root.preview(true);
            }
          }
        }
      }

      // tiny thumbnail
      ClippingRectangle {
        id: thumb
        visible: row.image
        x: 14
        y: (root.rowH - height) / 2
        width: 36
        height: 36
        radius: 9
        color: Theme.ui.dim
        Image {
          anchors.fill: parent
          source: Launcher.thumbs[row.modelData.id] ?? ""
          sourceSize.width: 72
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          opacity: status === Image.Ready ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: Theme.base } }
        }
      }

      // one line
      Text {
        id: line
        x: row.image ? thumb.x + thumb.width + 12 : 16
        // room for the ›
        width: row.width - x - 44
        y: Math.round((root.rowH - implicitHeight) / 2)
        text: row.image ? "Image · " + row.modelData.text.replace(/^\[\[ binary data |\s*\]\]$/g, "") : row.modelData.text
        color: row.image ? Theme.ui.muted : Theme.ui.fg
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font.family: row.mono ? Theme.mono : Theme.font
        font.pixelSize: Theme.fontMedium
        opacity: row.isOpen && !row.image && row.extra > 0 ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
      }

      // up to five lines, in place of the one line
      Text {
        id: body
        x: 16
        y: line.y
        width: row.width - 60
        text: row.image ? "" : row.full
        color: Theme.ui.fg
        wrapMode: Text.WrapAnywhere
        maximumLineCount: 5
        elide: Text.ElideRight
        textFormat: Text.PlainText
        font: line.font
        opacity: row.isOpen && row.extra > 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
      }

      // big image, kept in proportion
      Image {
        visible: row.image
        x: 16
        y: root.rowH - 8
        width: row.width - 32
        height: row.imageH
        horizontalAlignment: Image.AlignLeft
        source: row.image && row.shown ? Launcher.thumbs[row.modelData.id] ?? "" : ""
        sourceSize.height: 320
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        opacity: row.isOpen && status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.base } }
      }
    }
  }

  // clear all: the first Ctrl+Shift+D arms it
  Rectangle {
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 12
    anchors.horizontalCenter: parent.horizontalCenter
    width: warn.implicitWidth + 28
    height: 30
    radius: 15
    color: Theme.ui.base
    border.width: 1
    border.color: Qt.alpha(Theme.ui.danger, 0.4)
    opacity: Launcher.wipeArmed ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.base } }
    Text {
      id: warn
      anchors.centerIn: parent
      text: "Ctrl+Shift+D again clears everything"
      color: Theme.ui.danger
      font.family: Theme.font
      font.pixelSize: Theme.fontLabel
      font.weight: Font.DemiBold
    }
  }
}
