import QtQuick
import Quickshell
import Quickshell.Bluetooth

// bluetooth: paired devices, pairing new ones
Column {
  id: root
  width: parent?.width ?? 0
  spacing: 14

  property string openName: ""
  property string confirm: ""
  property string failed: ""
  // looks for devices only while this is on and the section is on screen
  property bool pairing: false
  readonly property bool searching: pairing && Settings.open && Control.btOn
  Connections {
    target: Control
    function onBtOnChanged() { if (!Control.btOn) root.pairing = false; }
  }
  Binding { target: Control; property: "findSettings"; value: root.searching }
  Component.onDestruction: Control.findSettings = false

  // both lists hold still while confirming or with a new device open
  readonly property bool hold: !!confirm || (pairing && Control.btList.some(d => d.address === openName && !d.paired))
  property var frozen: null
  onHoldChanged: frozen = hold ? Control.btList.map(d => d.address) : null
  readonly property var devs: {
    if (!hold || !frozen)
      return Control.btList;
    const by = new Map(Control.btList.map(d => [d.address, d]));
    return frozen.map(k => by.get(k)).filter(Boolean);
  }
  readonly property var mine: devs.filter(d => d.paired)
  readonly property var fresh: devs.filter(d => !d.paired)
  // rows that left fold away first; a device that moved lists is still found in devs
  KeepList { id: keepMine; source: root.mine; key: "address" }
  KeepList { id: keepFresh; source: root.fresh; key: "address" }
  function dev(a) { return devs.find(d => d.address === a) ?? null; }
  onDevsChanged: if (confirm && !devs.some(d => d.address === confirm)) confirm = ""
  function pick(a) {
    confirm = "";
    failed = "";
    openName = openName === a ? "" : a;
  }
  // devices found after the page opened grow in
  property bool ready: false
  Component.onCompleted: Qt.callLater(() => root.ready = true)
  function kind(d) {
    const t = (d.icon || "").replace(/^audio-|^input-/, "").replace(/-/g, " ");
    return t ? t[0].toUpperCase() + t.slice(1) : "";
  }

  SettingCard {
    SettingRow {
      line: false
      title: "Bluetooth"
      sub: Control.adapter ? Control.adapter.name : ""
      Switch { checked: Control.btOn; onToggled: Control.toggleBt() }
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
    shown: Control.btOn
    Head { text: "My devices" }
    SettingCard {
      Fold {
        shown: keepMine.rows.length === 0
        clip: true
        Item {
          width: parent.width
          height: 58
          Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "No devices yet"; color: Theme.ui.muted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
        }
      }
      Repeater {
        model: ScriptModel { values: keepMine.rows }
        ManageRow {
          id: row
          required property string modelData
          required property int index
          readonly property var it: root.dev(modelData)
          leaving: keepMine.leaving(modelData)
          onGone: keepMine.done(modelData)
          readonly property bool isOpen: root.openName === modelData
          readonly property string battery: it?.batteryAvailable ? Math.round(it.battery * 100) + "%" : ""
          grow: root.ready
          order: index
          line: index > 0
          last: index === keepMine.rows.length - 1
          title: it?.name ?? ""
          sub: !it ? "" : it.state === BluetoothDeviceState.Connecting ? "Connecting…" : it.connected ? "Connected" + (battery ? " · " + battery : "") : "Not connected"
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
          icon: Glyph { anchors.centerIn: parent; name: "bluetooth"; on: true; color: row.inUse ? Theme.ui.accent : Theme.ui.fg }
          Detail { k: "Type"; v: row.it ? root.kind(row.it) : "" }
          Detail { k: "Battery"; v: row.battery }
          Detail { k: "Address"; v: row.modelData }
          Row {
            spacing: 10
            Text { anchors.verticalCenter: parent.verticalCenter; width: 90; text: "Auto-connect"; color: Theme.ui.muted; font.family: Theme.font; font.pixelSize: Theme.fontSmall }
            Switch { checked: !!row.it?.trusted; onToggled: on => { if (row.it) row.it.trusted = on; } }
          }
          Row {
            spacing: 8
            Pill { visible: !row.it?.connected; text: "Connect"; strong: true; onClicked: { if (row.it) row.it.connect(); } }
            Pill { visible: !!row.it?.connected; text: "Disconnect"; onClicked: { if (row.it) row.it.disconnect(); } }
            Pill { text: "Forget"; onClicked: root.confirm = row.modelData }
          }
        }
      }
    }

    // pairing
    Item {
      width: parent.width
      height: 30
      Head { anchors.verticalCenter: parent.verticalCenter; text: root.pairing ? "Looking for devices…" : "Other devices" }
      Pill {
        anchors.right: parent.right
        anchors.rightMargin: 4
        text: root.pairing ? "Done" : "Pair new device"
        strong: !root.pairing
        onClicked: {
          root.pairing = !root.pairing;
          root.openName = "";
        }
      }
    }
    Fold {
      shown: root.searching
      SettingCard {
        Fold {
          shown: keepFresh.rows.length === 0
          clip: true
          Item {
            width: parent.width
            height: 58
            Text { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "Put the device in pairing mode"; color: Theme.ui.muted; font.family: Theme.font; font.pixelSize: Theme.fontSize }
          }
        }
        Repeater {
          model: ScriptModel { values: keepFresh.rows }
          ManageRow {
            id: nu
            required property string modelData
            required property int index
            readonly property var it: root.dev(modelData)
            leaving: keepFresh.leaving(modelData)
            onGone: keepFresh.done(modelData)
            grow: root.ready
            order: index
            line: index > 0
            last: index === keepFresh.rows.length - 1
            title: it?.name ?? ""
            sub: !it ? "" : root.failed === modelData ? "Couldn't pair" : it.pairing ? "Pairing…" : root.kind(it)
            open: root.openName === modelData
            onToggle: root.pick(modelData)
            icon: Glyph { anchors.centerIn: parent; name: "bluetooth"; on: true; color: Theme.ui.fg }
            // shortcut: no BlueZ agent, so devices that ask for a PIN won't pair; add an agent if one is ever needed
            Pill {
              text: "Pair"
              strong: true
              enabled: !nu.it?.pairing
              onClicked: {
                root.failed = "";
                if (nu.it)
                  nu.it.pair();
              }
            }
            Connections {
              target: nu.it
              function onPairedChanged() {
                if (!nu.it.paired)
                  return;
                nu.it.trusted = true;
                nu.it.connect();
                root.openName = "";
              }
              function onPairingChanged() { if (!nu.it.pairing && !nu.it.paired) root.failed = nu.it.address; }
            }
          }
        }
      }
    }
  }
}
