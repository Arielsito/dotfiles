import QtQuick

// text field in a pill; Enter or leaving it saves
Item {
  id: root
  property string text
  property string placeholder
  property int maxLength: 256
  // live typing, for search
  property alias edited: input.text
  signal accepted(string text)
  // a list under it takes ↑/↓; else they change the section
  property bool arrows: false
  // search fields only act on Enter
  property bool saveOnBlur: true
  // search: a filled rectangle in the selected color, no outline
  property bool filled: false
  signal up()
  signal down()
  implicitWidth: 260
  implicitHeight: 32
  // shows the saved value whenever it isn't being edited
  onTextChanged: if (!input.activeFocus) input.text = text
  Component.onCompleted: input.text = text
  function focusIn() { input.forceActiveFocus(); }

  Rectangle {
    anchors.fill: parent
    radius: root.filled ? 10 : height / 2
    color: root.filled ? Qt.darker(Theme.dim, 1.8) : "transparent"
    border.width: root.filled ? 0 : 1
    border.color: input.activeFocus ? Qt.alpha(Theme.accent, 0.6) : area.containsMouse ? Theme.occupied : Theme.dim
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }
  }
  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.IBeamCursor
    onPressed: input.forceActiveFocus()
  }
  Text {
    x: 14
    anchors.verticalCenter: parent.verticalCenter
    text: root.placeholder
    color: Theme.muted
    font: input.font
    opacity: input.text ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
  }
  TextInput {
    id: input
    x: 14
    width: parent.width - 28
    anchors.verticalCenter: parent.verticalCenter
    clip: true
    maximumLength: root.maxLength
    activeFocusOnTab: true
    selectByMouse: true
    color: Theme.fg
    selectionColor: Qt.alpha(Theme.accent, 0.35)
    selectedTextColor: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    onAccepted: { root.accepted(text); focus = false; }
    onActiveFocusChanged: {
      if (activeFocus)
        return;
      if (root.saveOnBlur && text !== root.text)
        root.accepted(text);
      // a refused value goes back to the saved one
      Qt.callLater(() => { if (!input.activeFocus) input.text = root.text; });
    }
    // Esc drops the edit, the window stays
    Keys.onEscapePressed: {
      text = root.text;
      focus = false;
    }
    Keys.onUpPressed: e => root.arrows ? root.up() : (e.accepted = false)
    Keys.onDownPressed: e => root.arrows ? root.down() : (e.accepted = false)
  }
}
