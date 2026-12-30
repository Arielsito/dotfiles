import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
  id: root
  readonly property int cardW: 150
  readonly property int bigW: Math.round(cardW * 1.55)
  // center + one full card + 4/5 of the next on each side
  implicitWidth: bigW + 2 * (2 * view.spacing + 1.8 * cardW)
  implicitHeight: 226

  readonly property string name: (Themes.images[Themes.selected] ?? "").split("/").pop()
  // text in only once the island is about this wide: no words cut mid-morph
  property real textIn: 1

  focus: true
  Keys.onPressed: e => {
    const ctrl = e.modifiers & Qt.ControlModifier;
    if (e.key === Qt.Key_Escape)
      Themes.close();
    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)
      Themes.apply();
    else if (e.key === Qt.Key_Left || (ctrl && e.key === Qt.Key_H))
      Themes.move(-1);
    else if (e.key === Qt.Key_Right || (ctrl && e.key === Qt.Key_L))
      Themes.move(1);
    else
      return;
    e.accepted = true;
  }

  // header
  Text {
    x: 22
    y: 18
    text: "Wallpaper"
    opacity: root.textIn
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontLarge
    font.weight: Font.DemiBold
  }

  // carousel
  ListView {
    id: view
    y: 50
    width: parent.width
    // clip
    clip: true
    height: 136
    orientation: ListView.Horizontal
    spacing: 10
    model: Themes.images
    currentIndex: Themes.selected
    highlightRangeMode: ListView.StrictlyEnforceRange
    preferredHighlightBegin: (width - root.bigW) / 2
    preferredHighlightEnd: (width + root.bigW) / 2
    // snaps while hidden, glides while you browse
    highlightMoveDuration: root.opacity === 1 ? Theme.base : 0
    interactive: false

    delegate: Item {
      id: card
      required property string modelData
      required property int index
      readonly property bool isCurrent: index === Themes.selected
      width: isCurrent ? root.bigW : root.cardW
      height: view.height
      Behavior on width { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }

      ClippingRectangle {
        anchors.centerIn: parent
        width: parent.width
        height: Math.round(width * 9 / 16)
        radius: card.isCurrent ? 14 : 11
        color: Theme.dim
        opacity: card.isCurrent ? 1 : cardArea.containsMouse ? 0.75 : 0.55
        border.width: card.isCurrent ? 2 : 1
        border.color: card.isCurrent ? Theme.accent : Qt.alpha(Theme.fg, 0.08)
        Behavior on opacity { NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }

        Image {
          anchors.fill: parent
          source: Themes.url(card.modelData)
          sourceSize.width: 480
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
        }

        MouseArea {
          id: cardArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: card.isCurrent ? Themes.apply() : Themes.selected = card.index
        }
      }
    }
  }

  // edge shade
  Rectangle {
    y: view.y
    width: 190
    height: view.height
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Theme.barBg }
      GradientStop { position: 1; color: Qt.alpha(Theme.barBg, 0) }
    }
  }
  Rectangle {
    x: parent.width - width
    y: view.y
    width: 190
    height: view.height
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Qt.alpha(Theme.barBg, 0) }
      GradientStop { position: 1; color: Theme.barBg }
    }
  }

  // footer
  Text {
    x: 22
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 14
    width: count.x - x - 16
    elide: Text.ElideMiddle
    opacity: root.textIn
    text: root.name
    color: Theme.occupied
    font.family: Theme.font
    font.pixelSize: Theme.fontSmall
  }

  Text {
    id: count
    anchors.right: parent.right
    anchors.rightMargin: 22
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 14
    opacity: root.textIn
    text: Themes.images.length ? (Themes.selected + 1) + "/" + Themes.images.length + "  ·  Enter to apply" : "No images in the wallpaper folder"
    color: Theme.occupied
    font.family: Theme.font
    font.features: { "tnum": 1 }
    font.pixelSize: Theme.fontSmall
  }
}
