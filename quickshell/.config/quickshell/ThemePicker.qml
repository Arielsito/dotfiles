import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
  id: root
  readonly property int cardW: 190
  // center + one full card + 4/5 of the next on each side
  implicitWidth: cardW + 2 * (2 * view.spacing + 1.8 * cardW)
  implicitHeight: 220

  readonly property string name: (Themes.images[Themes.selected] ?? "").split("/").pop()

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
    y: 16
    text: "Wallpaper"
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: 15
    font.weight: Font.DemiBold
  }

  // carousel
  ListView {
    id: view
    y: 50
    width: parent.width
    height: 130
    orientation: ListView.Horizontal
    spacing: 2
    model: Themes.images
    currentIndex: Themes.selected
    highlightRangeMode: ListView.StrictlyEnforceRange
    preferredHighlightBegin: (width - root.cardW) / 2
    preferredHighlightEnd: (width + root.cardW) / 2
    highlightMoveDuration: 220
    interactive: false

    delegate: Item {
      id: card
      required property string modelData
      required property int index
      readonly property bool isCurrent: index === Themes.selected
      width: root.cardW
      height: view.height

      ClippingRectangle {
        anchors.centerIn: parent
        width: parent.width
        height: Math.round(root.cardW * 9 / 16)
        radius: 14
        color: Theme.dim
        scale: card.isCurrent ? 1 : 0.92
        opacity: card.isCurrent ? 1 : 0.55
        border.width: card.isCurrent ? 2 : 1
        border.color: card.isCurrent ? Theme.accent : Qt.alpha(Theme.fg, 0.08)
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }

        Image {
          anchors.fill: parent
          source: "file://" + card.modelData
          sourceSize.width: 420
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
        }

        MouseArea {
          anchors.fill: parent
          onClicked: card.isCurrent ? Themes.apply() : Themes.selected = card.index
        }
      }
    }
  }

  // edge shade
  Rectangle {
    y: view.y
    width: 200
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
    width: 200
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
    text: root.name
    color: Theme.occupied
    font.family: Theme.font
    font.pixelSize: 11
  }

  Text {
    anchors.right: parent.right
    anchors.rightMargin: 22
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 14
    text: (Themes.selected + 1) + "/" + Themes.images.length + "  ·  Enter to apply"
    color: Theme.occupied
    font.family: Theme.font
    font.features: { "tnum": 1 }
    font.pixelSize: 11
  }
}
