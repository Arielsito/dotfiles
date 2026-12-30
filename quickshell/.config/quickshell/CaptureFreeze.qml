import QtQuick
import Quickshell
import Quickshell.Wayland

// frozen screen
PanelWindow {
  id: win
  required property var modelData
  screen: modelData
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "qs-capture"
  color: "transparent"

  readonly property bool mine: Capture.frozen !== "" && Capture.output === modelData.name
  onMineChanged: if (mine) photo.source = "file://" + Capture.frozen + "?" + Capture.stamp; else if (shown === 0) photo.source = ""
  // fade out only
  property real shown: mine && photo.status === Image.Ready ? 1 : 0
  Behavior on shown { enabled: win.shown > 0; NumberAnimation { duration: Theme.base; easing.type: Easing.OutCubic } }
  onShownChanged: if (shown === 0 && !mine) photo.source = ""
  mask: Region { item: win.mine ? full : none }
  Item { id: full; anchors.fill: parent }
  Item { id: none }

  Image {
    id: photo
    anchors.fill: parent
    cache: false
    opacity: win.shown
    visible: opacity > 0
    onStatusChanged: {
      if (status === Image.Error && win.mine) {
        Capture.from = "";
        Qt.callLater(Capture.thaw);
        Osd.notify("", "Capture failed", "", true, 3000);
      }
      if (status !== Image.Ready || !win.mine)
        return;
      Capture.scale = sourceSize.width / win.width;
      Capture.photoW = sourceSize.width;
      Capture.photoH = sourceSize.height;
      if (!Capture.open)
        Capture.covered();
    }
  }

  AreaSelect {
    anchors.fill: parent
    active: win.mine && Capture.open && Capture.option === "area"
  }

  // click outside: close
  MouseArea {
    anchors.fill: parent
    z: -1
    enabled: win.mine && Capture.option !== "area"
    onPressed: Shell.close("capture", true)
  }
}
