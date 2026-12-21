pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// open-meteo, no key; location by IP or a picked city
Singleton {
  id: root

  // { city, lat, lon }; manual wins over the IP one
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

  function fetch() {
    if (!place)
      return;
    get("https://api.open-meteo.com/v1/forecast?latitude=" + place.lat + "&longitude=" + place.lon
      + "&current=temperature_2m,relative_humidity_2m,weather_code,is_day"
      + "&daily=weather_code,temperature_2m_max,relative_humidity_2m_mean&forecast_days=4&timezone=auto", j => {
      if (!j?.current)
        return;
      apply(j);
      last = j;
      save();
    });
  }

  // approximate city by IP
  function locate() {
    get("https://ipinfo.io/json", j => {
      const ll = (j?.loc ?? "").split(",");
      if (ll.length !== 2)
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
    ready = false;
    save();
    fetch();
  }
  function useAuto() {
    manual = null;
    ready = false;
    save();
    auto ? fetch() : locate();
  }

  // city search, top 5
  property var matches: []
  property int asked: 0
  function search(q) {
    const n = ++asked;
    if (q.trim().length < 2) {
      matches = [];
      return;
    }
    get("https://geocoding-api.open-meteo.com/v1/search?count=5&name=" + encodeURIComponent(q.trim()), j => {
      if (n !== asked)
        return;
      matches = (j?.results ?? []).map(r => ({
        city: r.name,
        label: [r.name, r.admin1, r.country].filter(x => x).join(", "),
        lat: r.latitude,
        lon: r.longitude
      }));
    });
  }

  // state
  readonly property string file: Quickshell.env("HOME") + "/.local/state/quickshell/weather.json"
  function save() {
    writer.command = ["sh", "-c", "mkdir -p \"$(dirname \"$0\")\" && printf '%s' \"$1\" > \"$0\"", file,
      JSON.stringify({ manual: manual, auto: auto, autoAt: autoAt, last: last })];
    writer.running = true;
  }
  Process { id: writer }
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
      root.start();
    }
    onLoadFailed: root.start()
  }
  function start() {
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
