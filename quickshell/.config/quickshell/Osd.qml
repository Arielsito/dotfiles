pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Singleton {
  id: root

  property bool active: false
  property string kind: "volume" // "volume" | "brightness" | "notice"
  property real brightness: 0 // 0-1
  property bool hovered: false

  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property real volume: sink?.audio?.volume ?? 0
  readonly property bool muted: sink?.audio?.muted ?? false
  readonly property real value: kind === "volume" ? (muted ? 0 : volume) : brightness

  function show(k) {
    // the control center has its own sliders
    if (!ready || Control.open)
      return;
    kind = k;
    active = true;
    hide.interval = 1500;
    hide.restart();
  }

  // notices
  property string noticeIcon: ""   // "battery" | "wifi"
  property string noticeText: ""
  property string noticeDetail: ""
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
  readonly property bool hasBattery: !!bat?.ready && bat.isLaptopBattery
  readonly property real batLevel: bat?.energyCapacity > 0 ? bat.energy / bat.energyCapacity : 0
  readonly property bool plugged: !UPower.onBattery
  readonly property string batPercent: Math.round(batLevel * 100) + "%"
  property int lowStage: 0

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
  readonly property var wifiDev: (Networking.devices?.values ?? []).find(d => d?.type === DeviceType.Wifi) ?? null
  readonly property var wifiNet: (wifiDev?.networks?.values ?? []).find(n => n?.connected) ?? null
  readonly property string ssid: wifiNet ? wifiNet.name : ""
  readonly property int wifiSignal: Networking.wifiEnabled && wifiNet ? Math.round(wifiNet.signalStrength * 100) : -1
  readonly property bool wifiOff: !Networking.wifiEnabled

  onSsidChanged: {
    if (ssid)
      notify("wifi", "Connected", ssid, false, 2500);
    else
      notify("wifi", wifiOff ? "Wifi off" : "Disconnected", "", false, 2500);
  }

  function set(v) {
    v = Math.max(0, Math.min(1, v));
    if (kind === "volume") {
      if (!sink?.audio)
        return;
      sink.audio.muted = false;
      sink.audio.volume = v;
    } else {
      v = Math.max(0.01, v);
      brightness = v;
      Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(v * 100) + "%"]);
      show("brightness");
    }
  }

  function setBrightness(v) {
    brightness = Math.max(0.01, Math.min(1, v));
    Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(brightness * 100) + "%"]);
  }

  // keys announce
  function readBrightness(announce) {
    bctl.announce = !!announce;
    bctl.running = true;
  }

  function toggleMute() {
    if (sink?.audio)
      sink.audio.muted = !sink.audio.muted;
  }

  property bool ready: false
  Timer {
    interval: 1500
    running: true
    onTriggered: {
      root.ready = true;
      root.checkLow();
    }
  }

  Timer {
    id: hide
    interval: 1500
    onTriggered: root.hovered ? restart() : root.active = false
  }

  PwObjectTracker { objects: [root.sink] }

  Connections {
    target: root.sink?.audio ?? null
    function onVolumeChanged() { root.show("volume"); }
    function onMutedChanged() { root.show("volume"); }
  }

  Process {
    id: bctl
    property bool announce: false
    command: ["brightnessctl", "-m", "-c", "backlight"]
    stdout: StdioCollector {
      onStreamFinished: {
        const f = text.trim().split(",");
        const cur = parseInt(f[2]), max = parseInt(f[4]);
        if (!(max > 0) || isNaN(cur))
          return;
        root.brightness = Math.max(0, Math.min(1, cur / max));
        if (bctl.announce)
          root.show("brightness");
      }
    }
  }

  IpcHandler {
    target: "osd"
    function brightness(): void { root.readBrightness(true); }
  }
}
