import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// wifi: the network in use, nearby ones, saved ones out of range
Column {
  id: root
  width: parent?.width ?? 0
  spacing: 14

  property string openName: ""
  property string confirm: ""
  property bool typing: false
  property string failed: ""
  // the list holds still while typing or confirming
  readonly property bool hold: !!confirm || typing
  property var frozen: null
  onHoldChanged: {
    frozen = hold ? Osd.wifiList.map(n => n.name) : null;
    if (!hold)
      saved.reload();
  }
  readonly property var nets: {
    if (!hold || !frozen)
      return Osd.wifiList;
    const by = new Map(Osd.wifiList.map(n => [n.name, n]));
    return frozen.map(k => by.get(k)).filter(Boolean);
  }
  readonly property var net: Osd.wifiNet
  // what was being confirmed went away
  onNetsChanged: if (confirm && !confirm.startsWith("saved:") && !nets.some(n => n.name === confirm)) confirm = ""
  onAwayChanged: if (confirm.startsWith("saved:") && !away.some(k => "saved:" + k.uuid === confirm)) confirm = ""
  function pick(name) {
    confirm = "";
    failed = "";
    openName = openName === name ? "" : name;
  }

  // scan while the section is on screen
  readonly property bool scanning: Settings.open && Control.wifiOn
  // a Binding isn't undone when the page goes, so stop by hand
  Binding { target: Osd; property: "scanSettings"; value: root.scanning }
  Component.onDestruction: Osd.scanSettings = false
  // rows found after the page opened grow in
  property bool ready: false
  Component.onCompleted: {
    Qt.callLater(() => root.ready = true);
    saved.reload();
    if (net && Osd.wifiDev)
      details.running = true;
  }

  // addresses of the network in use, only shown
  property var addr: []
  Process {
    id: details
    command: ["nmcli", "-t", "-g", "IP4.ADDRESS,IP4.GATEWAY,IP4.DNS", "device", "show", Osd.wifiDev?.name ?? ""]
    stdout: StdioCollector {
      onStreamFinished: {
        root.addr = text.split("\n");
        // just connected: no address until DHCP is done, so ask again
        if (!root.addr[0] && root.net && redo.tries++ < 10)
          redo.start();
      }
    }
  }
  Timer {
    id: redo
    property int tries: 0
    interval: 2000
    onTriggered: if (root.net && Osd.wifiDev) details.running = true
  }
  onNetChanged: {
    addr = [];
    redo.stop();
    redo.tries = 0;
    if (net && Osd.wifiDev)
      details.running = true;
  }

  // saved networks: nmcli knows the ones out of range too
  // shortcut: matched to nearby ones by connection name, which is the SSID unless renamed by hand
  property var known: []
  readonly property var away: known.filter(k => !nets.some(n => n.name === k.name))
  // rows that left fold away first
  // nmtui edit takes the uuid; a nearby network is matched to its connection by name
  function conn(name) {
    const k = known.find(c => c.name === name);
    return k ? k.uuid : name;
  }
  KeepList { id: keepNear; source: root.nets; key: "name" }
  KeepList { id: keepAway; source: root.away; key: "uuid" }
  Process {
    id: saved
    function reload() { if (!root.hold) running = true; }
    command: ["nmcli", "-t", "-f", "UUID,TYPE,NAME", "connection", "show"]
    stdout: StdioCollector {
      onStreamFinished: root.known = text.split("\n").filter(l => l.includes(":802-11-wireless:")).map(l => {
        const name = l.slice(l.indexOf(":802-11-wireless:") + 17).replace(/\\([:\\])/g, "$1");
        return { uuid: l.slice(0, l.indexOf(":")), name: name };
      })
    }
  }
  Process {
    id: drop
    onExited: saved.reload()
  }
  Connections {
    target: Settings
    function onOpenChanged() { if (Settings.open) saved.reload(); }
  }
  Connections {
    target: Osd
    function onWifiNetChanged() { saved.reload(); }
  }

  SettingCard {
    SettingRow {
      line: false
      title: "Wi-Fi"
      sub: Osd.wifiDev ? Osd.wifiDev.name + " · " + Osd.wifiDev.address : ""
      Switch { checked: Control.wifiOn; onToggled: Control.toggleWifi() }
    }
  }

  component Detail: Row {
    property string k
    property string v
    visible: !!v
    spacing: 8
    Text { width: 90; text: parent.k; color: Theme.ui.muted; font.family: Theme.font; font.pixelSize: Theme.fontSmall }
    Text { text: parent.v; color: Theme.ui.fg; font.family: Theme.font; font.pixelSize: Theme.fontSmall }
  }
  component Head: Text {
    x: 18
    color: Theme.ui.muted
    font.family: Theme.font
    font.pixelSize: Theme.fontLabel
    font.weight: Font.DemiBold
  }

  Fold {
    shown: Control.wifiOn
    Head { text: "Networks" }
    SettingCard {
      Fold {
        shown: keepNear.rows.length === 0
        clip: true
        Item {
          width: parent.width
          height: 58
          Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "Looking for networks…"; color: Theme.ui.muted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        }
      }
      Repeater {
        model: ScriptModel { values: keepNear.rows }
        ManageRow {
          id: row
          required property string modelData
          required property int index
          // null once it left: every use takes that
          readonly property var it: keepNear.get(modelData)
          leaving: keepNear.leaving(modelData)
          onGone: keepNear.done(modelData)
          readonly property bool isOpen: root.openName === modelData
          function join(t) {
            if (!t)
              return;
            root.failed = "";
            if (it)
              it.connectWithPsk(t);
            key.clear();
          }
          readonly property bool needsKey: !!it && !it.known && it.security !== WifiSecurityType.Open
          readonly property bool enterprise: !!it && (it.security === WifiSecurityType.Wpa2Eap || it.security === WifiSecurityType.WpaEap || it.security === WifiSecurityType.Wpa3SuiteB192)
          // the last signal stays while it leaves
          property real sig: 0
          Binding on sig { when: !!row.it; value: row.it?.signalStrength ?? 0; restoreMode: Binding.RestoreNone }
          grow: root.ready
          order: index
          line: index > 0
          last: index === keepNear.rows.length - 1
          title: modelData
          sub: !it ? "" : root.failed === it.name ? "Couldn't connect" : it.stateChanging ? "Connecting…" : it.connected ? "Connected" : it.known ? "Saved" : it.security === WifiSecurityType.Open ? "Open" : "Secured"
          inUse: !!it?.connected
          open: isOpen
          confirming: isOpen && root.confirm === modelData
          onToggle: root.pick(modelData)
          onCancel: root.confirm = ""
          onForget: {
            root.confirm = "";
            root.openName = "";
            if (it)
              it.forget();
          }
          Connections {
            target: row.it
            function onConnectionFailed() { root.failed = row.modelData; }
          }
          icon: WifiIcon {
            anchors.centerIn: parent
            signal: Math.round(row.sig * 100)
            tint: row.inUse ? Theme.ui.accent : Theme.ui.fg
            unlit: Theme.ui.occupied
          }
          Detail { k: "Signal"; v: Math.round(row.sig * 100) + "%" }
          Detail { k: "Security"; v: row.it ? WifiSecurityType.toString(row.it.security) : "" }
          Detail { k: "IP"; v: row.inUse ? (root.addr[0] ?? "") : "" }
          Detail { k: "Gateway"; v: row.inUse ? (root.addr[1] ?? "") : "" }
          Detail { k: "DNS"; v: row.inUse ? (root.addr[2] ?? "").replace(/ \| /g, ", ") : "" }
          Text {
            visible: row.enterprise && !row.it?.known
            text: "Enterprise networks aren't supported here yet."
            color: Theme.ui.muted
            font.family: Theme.font
            font.pixelSize: Theme.fontSmall
          }
          // shortcut: enterprise (EAP) networks can't be joined here, add a form if one is ever needed
          Field {
            id: key
            visible: row.needsKey && !row.enterprise
            width: Math.min(260, parent.width)
            secret: true
            saveOnBlur: false
            placeholder: "Password"
            onTypingChanged: root.typing = typing
            onAccepted: t => row.join(t)
            Connections {
              target: row
              function onIsOpenChanged() { if (!row.isOpen) key.clear(); }
              // the network went away mid-typing: the list lets go
              function onLeavingChanged() { if (row.leaving) { key.clear(); root.typing = false; } }
            }
            Component.onDestruction: if (typing) root.typing = false
          }
          Row {
            spacing: 8
            Pill {
              visible: row.needsKey && !row.enterprise
              text: "Connect"
              strong: true
              enabled: !!key.edited
              onClicked: row.join(key.edited)
            }
            Pill {
              visible: !!row.it && !row.it.connected && !row.needsKey
              text: "Connect"
              strong: true
              onClicked: { root.failed = ""; if (row.it) row.it.connect(); }
            }
            Pill { visible: !!row.it?.connected; text: "Disconnect"; onClicked: { if (row.it) row.it.disconnect(); } }
            // nmtui, straight to this connection
            Pill { visible: !!row.it?.known && !!Control.tools.nmtui; text: "Advanced"; onClicked: Control.tui(["nmtui", "edit", root.conn(row.modelData)]) }
            Pill { visible: !!row.it?.known; text: "Forget"; onClicked: root.confirm = row.modelData }
          }
        }
      }
    }

    Fold {
      shown: keepAway.rows.length > 0
      Head { text: "Saved, not nearby" }
      SettingCard {
        Repeater {
          model: ScriptModel { values: keepAway.rows }
          ManageRow {
            id: far
            required property string modelData
            required property int index
            readonly property var it: keepAway.get(modelData)
            leaving: keepAway.leaving(modelData)
            onGone: keepAway.done(modelData)
            readonly property string key: "saved:" + modelData
            grow: root.ready
            order: index
            line: index > 0
            last: index === keepAway.rows.length - 1
            title: it?.name ?? ""
            sub: "Saved"
            open: root.openName === key
            confirming: open && root.confirm === key
            onToggle: root.pick(key)
            onCancel: root.confirm = ""
            onForget: {
              root.confirm = "";
              root.openName = "";
              drop.exec(["nmcli", "connection", "delete", "uuid", modelData]);
            }
            icon: WifiIcon { anchors.centerIn: parent; signal: -1; unlit: Theme.ui.occupied }
            Row {
              spacing: 8
              // nmtui, straight to this connection
              Pill { visible: !!Control.tools.nmtui; text: "Advanced"; onClicked: Control.tui(["nmtui", "edit", far.modelData]) }
              Pill { text: "Forget"; onClicked: root.confirm = far.key }
            }
          }
        }
      }
    }
  }
}
