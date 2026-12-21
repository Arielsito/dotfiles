pragma Singleton
import QtQuick
import Quickshell

// open-meteo, no key
Singleton {
  id: root
  // city
  readonly property string city: ""
  readonly property real lat: 0
  readonly property real lon: 0

  property bool ready: false
  property int temp: 0
  property int humidity: 0
  property int code: 0
  property bool day: true
  // next days: { date, max, code, humidity }
  property var days: []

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

  function fetch() {
    const xhr = new XMLHttpRequest();
    xhr.onreadystatechange = () => {
      if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200)
        return;
      try {
        const j = JSON.parse(xhr.responseText);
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
      } catch (e) {}
    };
    xhr.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
      + "&current=temperature_2m,relative_humidity_2m,weather_code,is_day"
      + "&daily=weather_code,temperature_2m_max,relative_humidity_2m_mean&forecast_days=4&timezone=auto");
    xhr.send();
  }

  Timer {
    // retry soon until the first answer
    interval: root.ready ? 30 * 60 * 1000 : 30 * 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.fetch()
  }
}
