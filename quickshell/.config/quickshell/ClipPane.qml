import QtQuick
import Quickshell.Widgets

// clipboard: entries | preview
Item {
  id: root
  property int rowH: 40
  readonly property color tint: Launcher.modes.clip.color
  readonly property var sel: Launcher.clipSel
  readonly property string colorText: sel && !sel.image ? sel.text.trim() : ""
  readonly property bool isColor: /^(#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})|rgba?\([\d\s.,%]+\)|hsla?\([\d\s.,%deg]+\))$/i.test(colorText)
  function codeLike(t) { return /\n|[{};<>$|=`\\]|^\s*(sudo|git|cd|ls|cat|npm|pnpm|yay|pacman|ssh|cp|mv|rm|qs|niri)\b/.test(t); }

  // empty
  Text {
    anchors.centerIn: parent
    // only once the list is read, or it flashes while loading
    opacity: Launcher.clipsLoaded && !Launcher.results.length ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.quick } }
    text: Launcher.clips.length ? "No matches" : "Nothing copied yet"
    color: Theme.muted
    font.family: Theme.font
    font.pixelSize: Theme.fontMedium
  }

  // entries
  ListView {
    id: entries
    x: 8
    y: 8
    width: 380
    height: parent.height - 16
    clip: true
    model: Launcher.mode === "clip" ? Launcher.results : []
    currentIndex: Launcher.selected
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: 120
    highlight: Rectangle {
      radius: 10
      color: Qt.alpha(Theme.fg, 0.06)
      Rectangle {
        x: 3
        width: 3
        height: parent.height * 0.5
        anchors.verticalCenter: parent.verticalCenter
        radius: 1.5
        color: root.tint
      }
    }

    delegate: Item {
      id: row
      required property var modelData
      required property int index
      width: entries.width
      height: root.rowH
      Component.onCompleted: if (modelData.image) Launcher.thumb(modelData.id)

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: Launcher.selected = row.index
        onClicked: Launcher.activate(row.index)
      }

      // image thumbnail
      ClippingRectangle {
        id: thumb
        visible: row.modelData.image
        x: 14
        width: 28
        height: 28
        anchors.verticalCenter: parent.verticalCenter
        radius: 6
        color: Theme.dim
        Image {
          anchors.fill: parent
          source: Launcher.thumbs[row.modelData.id] ?? ""
          sourceSize.width: 56
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          opacity: status === Image.Ready ? 1 : 0
          Behavior on opacity { NumberAnimation { duration: Theme.quick } }
        }
      }

      Text {
        x: row.modelData.image ? thumb.x + thumb.width + 10 : 16
        width: row.width - x - 12
        anchors.verticalCenter: parent.verticalCenter
        text: row.modelData.image ? "Image · " + row.modelData.text.replace(/^\[\[ binary data |\s*\]\]$/g, "") : row.modelData.text
        color: row.modelData.image ? Theme.muted : Theme.fg
        elide: Text.ElideRight
        maximumLineCount: 1
        textFormat: Text.PlainText
        font.family: !row.modelData.image && root.codeLike(row.modelData.text) ? Theme.mono : Theme.font
        font.pixelSize: Theme.fontSize
      }
    }
  }

  // divider
  Rectangle {
    x: entries.x + entries.width + 8
    y: 16
    width: 1
    height: parent.height - 32
    color: Theme.dim
    opacity: Launcher.results.length ? 1 : 0
  }

  // preview
  Item {
    id: preview
    x: entries.x + entries.width + 25
    y: 16
    width: parent.width - x - 20
    height: parent.height - 32
    opacity: root.sel ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.quick } }

    // image
    Image {
      anchors.fill: parent
      visible: !!root.sel?.image
      source: root.sel?.image ? Launcher.thumbs[root.sel.id] ?? "" : ""
      fillMode: Image.PreserveAspectFit
      asynchronous: true
    }

    // color
    Column {
      visible: root.isColor
      anchors.centerIn: parent
      spacing: 14
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 120
        height: 120
        radius: 22
        color: root.isColor ? root.colorText : "transparent"
        border.width: 1
        border.color: Theme.dim
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.colorText
        color: Theme.fg
        font.family: Theme.mono
        font.pixelSize: Theme.fontLarge
      }
    }

    // text
    Flickable {
      visible: !root.sel?.image && !root.isColor
      anchors.fill: parent
      contentHeight: body.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      clip: true
      Text {
        id: body
        width: parent.width
        text: Launcher.clipText || (root.sel?.text ?? "")
        color: Theme.fg
        wrapMode: Text.WrapAnywhere
        textFormat: Text.PlainText
        font.family: root.codeLike(text) ? Theme.mono : Theme.font
        font.pixelSize: Theme.fontSize
        lineHeight: 1.15
      }
    }

    // clear all: the first Ctrl+Shift+D arms it
    Rectangle {
      anchors.bottom: parent.bottom
      anchors.horizontalCenter: parent.horizontalCenter
      width: warn.implicitWidth + 28
      height: 32
      radius: 16
      color: Qt.alpha(Theme.danger, 0.16)
      opacity: Launcher.wipeArmed ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Theme.quick } }
      Text {
        id: warn
        anchors.centerIn: parent
        text: "Ctrl+Shift+D again clears everything"
        color: Theme.danger
        font.family: Theme.font
        font.pixelSize: Theme.fontLabel
        font.weight: Font.DemiBold
      }
    }
  }
}
