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
  // passwords: dots, nothing kept
  property bool secret: false
  // search: reached with "/", not Tab
  property bool tabStop: true
  readonly property bool typing: input.activeFocus || !!input.text
  function clear() { input.text = ""; input.focus = false; }
  signal up()
  signal down()
  implicitWidth: 260
  implicitHeight: 32
  // shows the saved value whenever it isn't being edited
  onTextChanged: if (!input.activeFocus) input.text = text
  Component.onCompleted: input.text = text
  function focusIn() { input.forceActiveFocus(); }

  // filled, a shade under the selected color, no outline
  Rectangle {
    anchors.fill: parent
    radius: 10
    // focus: a shade lighter, no outline or accent
    color: input.activeFocus ? Qt.tint(Theme.ui.field, Qt.alpha(Theme.ui.fg, 0.07)) : Theme.ui.field
    Behavior on color { ColorAnimation { duration: Theme.fast } }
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
    color: Theme.ui.muted
    font: input.font
    opacity: input.text ? 0 : 1
    // out fast, under the first letter
    Behavior on opacity { NumberAnimation { duration: input.text ? Theme.fast / 3 : Theme.fast } }
  }
  TextInput {
    id: input
    x: 14
    width: parent.width - 28
    anchors.verticalCenter: parent.verticalCenter
    clip: true
    maximumLength: root.maxLength
    echoMode: root.secret ? TextInput.Password : TextInput.Normal
    activeFocusOnTab: root.tabStop
    selectByMouse: true
    color: Theme.ui.fg
    selectionColor: Qt.alpha(Theme.ui.accent, 0.35)
    selectedTextColor: Theme.ui.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    onAccepted: { root.accepted(text); focus = false; }
    onActiveFocusChanged: {
      if (activeFocus)
        return;
      if (!root.saveOnBlur)
        return;
      if (text !== root.text)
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
