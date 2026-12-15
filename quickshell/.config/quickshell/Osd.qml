pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// What the bar's OSD shows. Volume comes from PipeWire events; brightness is
// pushed by niri's brightness keys with `qs ipc call osd brightness`.
Singleton {
  id: root

  property bool active: false
  property string kind: "volume" // "volume" | "brightness" | "notice"
  property real brightness: 0     // 0-1
  property bool hovered: false     // the mouse is over the OSD: keep it open

  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property real volume: sink?.audio?.volume ?? 0
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property real value: kind === "volume" ? (muted ? 0 : volume) : brightness

  function show(k) {
    if (!ready)
      return;
    kind = k;
    active = true;
    hide.interval = 1500;
    hide.restart();
  }

  // ---- notices: events shown in the middle piece (battery, charger, wifi) ----
  property string noticeIcon: ""   // "battery" | "wifi"
  property string noticeText: ""
  property string noticeDetail: "" // secondary, dimmer (percent, network name)
  property bool noticeUrgent: false

  function notify(icon, text, detail, urgent, ms) {
    if (!ready)
      return;
    noticeIcon = icon;
    noticeText = text;
    noticeDetail = detail;
    noticeUrgent = urgent;
    kind = "notice";
    active = true;
    hide.interval = ms;
    hide.restart();
  }

  // battery / charger
  readonly property var bat: UPower.displayDevice
  readonly property bool hasBattery: bat.ready && bat.isLaptopBattery
  readonly property real batLevel: bat.energyCapacity > 0 ? bat.energy / bat.energyCapacity : 0
  readonly property bool plugged: !UPower.onBattery // reacts faster than the battery's own state
  readonly property string batPercent: Math.round(batLevel * 100) + "%"
  property int lowStage: 0 // 0 ok, 1 warned at 15%, 2 warned at 5%: warn once per threshold

  function checkLow() {
    if (!hasBattery)
      return;
    if (plugged || batLevel > 0.2) {
      lowStage = 0;
    } else if (batLevel <= 0.05 && lowStage < 2) {
      lowStage = 2;
      notify("battery", "Plug in now", batPercent, true, 5000);
    } else if (batLevel <= 0.15 && lowStage < 1) {
      lowStage = 1;
      notify("battery", "Battery low", batPercent, true, 3500);
    }
  }
  onBatLevelChanged: checkLow()
  onPluggedChanged: {
    if (hasBattery)
      notify("battery", plugged ? "Charging" : "On battery", batPercent, false, 2500);
    checkLow();
  }

  // wifi
  readonly property var wifiDev: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
  readonly property var wifiNet: wifiDev ? (wifiDev.networks.values.find(n => n.connected) ?? null) : null
  readonly property string ssid: wifiNet ? wifiNet.name : ""
  readonly property int wifiSignal: Networking.wifiEnabled && wifiNet ? Math.round(wifiNet.signalStrength * 100) : -1
  readonly property bool wifiOff: !Networking.wifiEnabled

  onSsidChanged: {
    if (ssid)
      notify("wifi", "Connected", ssid, false, 2500);
    else
      notify("wifi", wifiOff ? "Wifi off" : "Disconnected", "", false, 2500);
  }

  // set from the OSD itself (click / drag / wheel)
  function set(v) {
    v = Math.max(0, Math.min(1, v));
    if (kind === "volume") {
      if (!sink?.audio)
        return;
      sink.audio.muted = false;
      sink.audio.volume = v;
    } else {
      v = Math.max(0.01, v); // never fully black
      brightness = v;
      Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(v * 100) + "%"]);
      show("brightness");
    }
  }

  function toggleMute() {
    if (sink?.audio)
      sink.audio.muted = !sink.audio.muted;
  }

  // PipeWire reports the initial volume as a change; don't pop the OSD at startup.
  property bool ready: false
  Timer {
    interval: 1500
    running: true
    onTriggered: {
      root.ready = true;
      root.checkLow(); // already low at login: warn once
    }
  }

  Timer {
    id: hide
    interval: 1500
    onTriggered: root.hovered ? restart() : root.active = false
  }

  // audio properties are only live while the node is tracked
  PwObjectTracker { objects: [root.sink] }

  Connections {
    target: root.sink?.audio ?? null
    function onVolumeChanged() { root.show("volume"); }
    function onMutedChanged() { root.show("volume"); }
  }

  Process {
    id: bctl
    command: ["brightnessctl", "-m", "-c", "backlight"]
    stdout: StdioCollector {
      onStreamFinished: {
        // device,class,current,percent,max
        const f = text.trim().split(",");
        if (f.length >= 5) {
          root.brightness = parseInt(f[2]) / parseInt(f[4]);
          root.show("brightness");
        }
      }
    }
  }

  IpcHandler {
    target: "osd"
    function brightness(): void { bctl.running = true; }
  }
}
