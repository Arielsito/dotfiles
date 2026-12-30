pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// open-meteo, no key; location by IP or a picked city
Singleton {
  id: root

  // { city, lat, lon }; manual wins over the IP one (kept in state, out of the repo)
  property var manual: null
  property var auto: null
  property real autoAt: 0
  readonly property var place: manual ?? auto
  readonly property bool located: !!place
  readonly property string city: place?.city ?? ""

  property bool ready: false
  property int temp: 0
  property int humidity: 0
  property int code: 0
  property bool day: true
  // next days: { date, max, code, humidity }
  property var days: []
  property var last: null

  readonly property string text: describe(code)
  readonly property string icon: glyph(code, day)

  function describe(c) {
    if (c === 0) return "Clear";
    if (c <= 2) return "Partly cloudy";
    if (c === 3) return "Overcast";
    if (c <= 48) return "Fog";
    if (c <= 57) return "Drizzle";
    if (c <= 67) return "Rain";
    if (c <= 77) return "Snow";
    if (c <= 82) return "Showers";
    if (c <= 86) return "Snow showers";
    return "Thunderstorm";
  }
  function glyph(c, d) {
    if (c <= 1) return d ? "sun" : "moon";
    if (c <= 3) return "cloud";
    if (c <= 48) return "fog";
    if (c <= 67 || (c >= 80 && c <= 82)) return "rain";
    if (c <= 86) return "snow";
    return "storm";
  }

  function get(url, done) {
    const xhr = new XMLHttpRequest();
    xhr.onreadystatechange = () => {
      if (xhr.readyState !== XMLHttpRequest.DONE)
        return;
      let j = null;
      try {
        if (xhr.status === 200)
          j = JSON.parse(xhr.responseText);
      } catch (e) {}
      done(j);
    };
    xhr.open("GET", url);
    xhr.send();
  }

  function apply(j) {
    temp = Math.round(j.current.temperature_2m);
    humidity = Math.round(j.current.relative_humidity_2m);
    code = j.current.weather_code;
    day = j.current.is_day === 1;
    days = j.daily.time.slice(1, 4).map((t, i) => ({
      date: new Date(t + "T12:00"),
      max: Math.round(j.daily.temperature_2m_max[i + 1]),
      code: j.daily.weather_code[i + 1],
      humidity: Math.round(j.daily.relative_humidity_2m_mean[i + 1])
    }));
    ready = true;
  }

  property int fetchSeq: 0
  function fetch() {
    if (!place)
      return;
    const n = ++fetchSeq;
    get("https://api.open-meteo.com/v1/forecast?latitude=" + place.lat + "&longitude=" + place.lon
      + "&current=temperature_2m,relative_humidity_2m,weather_code,is_day"
      + "&daily=weather_code,temperature_2m_max,relative_humidity_2m_mean&forecast_days=4&timezone=auto"
      + (Settings.unit === "F" ? "&temperature_unit=fahrenheit" : ""), j => {
      if (n !== fetchSeq || !j?.current)
        return;
      apply(j);
      last = j;
      save();
    });
  }

  // approximate city by IP
  function locate() {
    if (manual)
      return;
    get("https://ipinfo.io/json", j => {
      const ll = (j?.loc ?? "").split(",");
      if (ll.length !== 2 || isNaN(+ll[0]) || isNaN(+ll[1]))
        return;
      auto = { city: j.city ?? "", lat: +ll[0], lon: +ll[1] };
      autoAt = Date.now();
      save();
      if (!manual)
        fetch();
    });
  }

  function pick(p) {
    manual = p;
    refresh();
  }
  function useAuto() {
    manual = null;
    refresh();
  }
  // place or unit changed: the old answer no longer fits
  function refresh() {
    if (!started)
      return;
    ready = false;
    fetchSeq++;
    last = null;
    save();
    place ? fetch() : locate();
  }
  readonly property string unit: Settings.unit
  onUnitChanged: refresh()

  // city search
  property var matches: []
  property var pool: ({})
  property string query: ""
  property var inFlight: ({})
  // the key being asked for, or the one that failed
  property string loading: ""
  property string failed: ""
  function plain(t) { return (t ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase(); }
  // fuzzy score
  function fuzzy(q, t) {
    let i = 0, run = 0, score = 0;
    for (let k = 0; k < t.length && i < q.length; k++) {
      if (t[k] === q[i]) {
        run++;
        score += run * 2 + (k === i ? 3 : 0);
        i++;
      } else {
        run = 0;
      }
    }
    return i === q.length ? score : -1;
  }
  function rank() {
    const q = plain(query.trim()).replace(/\s+/g, "");
    const list = pool[q.slice(0, 3)] ?? [];
    matches = list
      .map(m => ({ m: m, s: fuzzy(q, plain(m.city).replace(/\s+/g, "")) }))
      .filter(x => x.s >= 0)
      .sort((a, b) => b.s - a.s || b.m.pop - a.m.pop)
      .slice(0, 5)
      .map(x => x.m);
  }
  function search(text) {
    query = text;
    const key = plain(text.trim()).replace(/\s+/g, "").slice(0, 3);
    failed = "";
    if (key.length < 3) {
      loading = "";
      matches = [];
      return;
    }
    if (pool[key]) {
      loading = "";
      rank();
      return;
    }
    matches = [];
    loading = key;
    if (inFlight[key])
      return;
    inFlight[key] = true;
    get("https://geocoding-api.open-meteo.com/v1/search?count=50&name=" + encodeURIComponent(key), j => {
      delete inFlight[key];
      const now = root.loading === key;
      if (now)
        root.loading = "";
      if (!j) {
        if (now)
          root.failed = key;
        return;
      }
      const p = Object.assign({}, pool);
      p[key] = (j?.results ?? []).map(r => ({
        city: r.name,
        label: [r.name, r.admin1, r.country].filter(x => x).join(", "),
        lat: r.latitude,
        lon: r.longitude,
        pop: r.population ?? 0
      }));
      pool = p;
      rank();
    });
  }

  // state
  readonly property string file: Quickshell.env("HOME") + "/.local/state/quickshell/weather.json"
  // one write at a time, the latest wins
  property bool dirty: false
  function save() {
    if (writer.running) {
      dirty = true;
      return;
    }
    dirty = false;
    writer.command = ["sh", "-c", "umask 077; mkdir -p \"$(dirname \"$0\")\" && printf '%s' \"$1\" > \"$0.tmp\" && mv -f \"$0.tmp\" \"$0\"", file,
      JSON.stringify({ manual: manual, auto: auto, autoAt: autoAt, last: last })];
    writer.running = true;
  }
  Process {
    id: writer
    onExited: if (root.dirty) root.save()
  }
  FileView {
    path: root.file
    printErrors: false
    onLoaded: {
      try {
        const s = JSON.parse(text());
        root.manual = s.manual ?? null;
        root.auto = s.auto ?? null;
        root.autoAt = s.autoAt ?? 0;
        root.last = s.last ?? null;
        if (root.last)
          root.apply(root.last);
      } catch (e) {}
      root.read = true;
    }
    onLoadFailed: root.read = true
  }
  // starts once both files are read
  property bool read: false
  property bool started: false
  readonly property bool canStart: read && Settings.loaded
  onCanStartChanged: if (canStart && !started) start()
  function start() {
    started = true;
    if (Date.now() - autoAt > 86400000)
      locate();
    fetch();
    ticker.running = true;
  }

  // network changed: maybe another city
  Connections {
    target: Osd
    function onSsidChanged() {
      if (Osd.ssid)
        root.locate();
    }
  }

  Timer {
    id: ticker
    // retry soon until the first answer
    interval: root.ready ? 30 * 60 * 1000 : 30 * 1000
    repeat: true
    onTriggered: {
      if (Date.now() - root.autoAt > 86400000)
        root.locate();
      root.fetch();
    }
  }
}
