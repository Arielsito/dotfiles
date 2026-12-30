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
  property bool hasBacklight: false
  Component.onCompleted: {
    readBrightness(false);
    readDdc();
  }

  // external monitors: output -> { bus, value, max }
  property var ddc: ({})
  readonly property var ddcHere: ddc[Shell.output] ?? null
  readonly property bool dimmable: !!ddcHere || (hasBacklight && /^(eDP|LVDS|DSI)/.test(Shell.output))
  readonly property real screenBrightness: ddcHere ? ddcHere.value : brightness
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
  // shot: the saved picture
  property string noticeImage: ""

  function notify(icon, text, detail, urgent, ms, image) {
    if (!ready)
      return;
    noticeImage = image ?? "";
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
    if (!hasBattery || !ready || !(bat.energyCapacity > 0))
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
    // last, so its warning is the one left on screen
    if (plugged || batLevel > 0.04)
      dying = false;
    else if (batLevel <= 0.03)
      dying = true;
  }
  onBatLevelChanged: checkLow()

  // critical: suspend before UPower powers off at 2% (no hibernate here)
  // on at 3%, off past 4% or plugged, so jitter around 3% doesn't restart it
  property bool dying: false
  property bool armed: false
  function warnDying() {
    armed = true;
    notify("battery", "Suspending in 30 s", batPercent, true, 5000);
  }
  onDyingChanged: {
    armed = false;
    if (dying) {
      warnDying();
      dyingTimer.restart();
    }
  }
  // warn, 30 s, suspend; after waking still low it warns again
  Timer {
    id: dyingTimer
    interval: 30000
    repeat: true
    running: root.dying
    onTriggered: {
      if (!root.armed) {
        root.warnDying();
      } else {
        root.armed = false;
        Quickshell.execDetached(["systemctl", "suspend"]);
      }
    }
  }
  onPluggedChanged: {
    if (hasBattery)
      notify("battery", plugged ? "Charging" : "On battery", batPercent, false, 2500);
    checkLow();
  }

  // wifi
  readonly property var wifiDev: (Networking.devices?.values ?? []).find(d => d?.type === DeviceType.Wifi) ?? null
  // the same list for the CC and Settings: connected, then saved, then by name
  readonly property var wifiList: (wifiDev?.networks?.values ?? [])
    .filter(n => n?.name)
    .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || a.name.localeCompare(b.name))
  // scanning while the CC or Settings asks for it
  property bool scanCC: false
  property bool scanSettings: false
  readonly property bool scanning: !!wifiDev && (scanCC || scanSettings)
  onScanningChanged: if (wifiDev) wifiDev.scannerEnabled = scanning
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
  // turned off while not connected: no ssid change to say it
  onWifiOffChanged: if (wifiOff && !ssid) notify("wifi", "Wifi off", "", false, 2500)

  function set(v) {
    v = Math.max(0, Math.min(1, v));
    if (kind === "volume") {
      Control.setVolume(sink, v);
    } else {
      setBrightness(v);
      show("brightness");
    }
  }

  function setBrightness(v) {
    brightness = Math.max(0.01, Math.min(1, v));
    Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(brightness * 100) + "%"]);
  }

  // focused screen
  function setScreenBrightness(v) {
    const d = ddcHere;
    if (!d)
      return setBrightness(v);
    v = Math.max(0, Math.min(1, v));
    ddc = Object.assign({}, ddc, { [Shell.output]: { bus: d.bus, max: d.max, value: v } });
    ddcWrites++;
    ddcWant = ["ddcutil", "--bus", String(d.bus), "--noverify", "setvcp", "10", String(Math.round(v * d.max))];
    ddcFlush();
  }

  // one write at a time, latest value wins
  property var ddcWant: null
  property int ddcWrites: 0
  function ddcFlush() {
    // one ddcutil per bus at a time
    if (!ddcWant || ddcSet.running || ddcGet.running)
      return;
    ddcSet.command = ddcWant;
    ddcWant = null;
    ddcSet.running = true;
  }

  function readDdc() {
    if (ddcGet.running || ddcSet.running || ddcWant)
      return;
    ddcGet.writes = ddcWrites;
    ddcGet.running = true;
  }

  // keys announce
  function readBrightness(announce) {
    bctl.announce = !!announce;
    bctl.running = true;
  }

  function toggleMute() {
    Control.toggleMute(sink);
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
        root.hasBacklight = true;
        if (bctl.announce)
          root.show("brightness");
      }
    }
  }

  Process {
    id: ddcSet
    onExited: root.ddcFlush()
  }

  // "HDMI-A-1 5 VCP 10 C 50 100" per monitor with DDC
  Process {
    id: ddcGet
    property int writes: 0
    command: ["sh", "-c", "ddcutil detect --brief 2>/dev/null | awk '/^Display/{ok=1; b=\"\"} /^Invalid/{ok=0} /I2C bus/{b=$NF} /DRM[_ ]connector/{c=$NF; sub(/^card[0-9]+-/,\"\",c); if (ok && b) print b, c}' | while read -r b c; do n=${b#/dev/i2c-}; echo \"$c $n $(ddcutil --bus \"$n\" getvcp 10 --brief 2>/dev/null)\"; done"]
    onExited: root.ddcFlush()
    stdout: StdioCollector {
      onStreamFinished: {
        // a slider write landed meanwhile: keep it
        if (ddcGet.writes !== root.ddcWrites)
          return;
        const map = {};
        for (const line of text.trim().split("\n")) {
          const f = line.trim().split(/\s+/);
          const cur = parseInt(f[5]), max = parseInt(f[6]);
          if (f[2] === "VCP" && max > 0 && !isNaN(cur))
            map[f[0]] = { bus: parseInt(f[1]), max: max, value: Math.max(0, Math.min(1, cur / max)) };
        }
        root.ddc = map;
      }
    }
  }

  // hotplug
  Connections {
    target: Quickshell
    function onScreensChanged() { root.readDdc(); }
  }

  IpcHandler {
    target: "osd"
    function brightness(): void { root.readBrightness(true); }
  }
}
