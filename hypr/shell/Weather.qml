pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Weather from Open-Meteo (free, no account). The city comes from System Settings, or from the internet connection.
Singleton {
    id: wx
    property string city: ""
    property real lat: NaN
    property real lon: NaN
    property int temp: 0
    property int high: 0
    property int low: 0
    property int code: -1
    property bool day: true
    property bool ok: false
    readonly property var kinds: ({ 0: "Sunny", 1: "Mostly sunny", 2: "Partly cloudy", 3: "Cloudy", 45: "Fog", 48: "Fog", 51: "Drizzle", 53: "Drizzle", 55: "Drizzle",
        61: "Rain", 63: "Rain", 65: "Heavy rain", 66: "Freezing rain", 67: "Freezing rain", 71: "Snow", 73: "Snow", 75: "Heavy snow", 77: "Snow",
        80: "Showers", 81: "Showers", 82: "Heavy showers", 85: "Snow showers", 86: "Snow showers", 95: "Thunderstorm", 96: "Thunderstorm", 99: "Thunderstorm" })
    readonly property string condition: ok ? (kinds[code] || "") : ""
    readonly property string icon: !ok ? "cloudy" : code <= 1 ? (day ? "sunny" : "night") : code === 2 ? (day ? "partly" : "partlyNight")
        : code === 3 ? "cloudy" : code <= 48 ? "fog" : code <= 67 ? (code >= 65 ? "pouring" : "rain") : code <= 77 ? "snow"
        : code <= 82 ? "rain" : code <= 86 ? "snow" : "storm"

    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function refresh() {
        const c = Prefs.weatherCity.trim();
        place.command = ["sh", "-c", c
            ? "curl -fsS --max-time 10 'https://geocoding-api.open-meteo.com/v1/search?count=1&name='" + q(encodeURIComponent(c))
            : "curl -fsS --max-time 10 https://ipwho.is/"];
        place.running = true;
    }
    Component.onCompleted: refresh()
    Connections { target: Prefs; function onWeatherCityChanged() { wx.ok = false; wx.refresh() } }
    Timer { interval: wx.ok ? 20 * 60 * 1000 : 30 * 1000; running: true; repeat: true; onTriggered: wx.refresh() }

    Process {
        id: place
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text), r = j.results ? j.results[0] : j;
                    if (!r || r.latitude === undefined) return;
                    wx.city = r.name || r.city || ""; wx.lat = r.latitude; wx.lon = r.longitude;
                    now.command = ["sh", "-c", "curl -fsS --max-time 10 'https://api.open-meteo.com/v1/forecast?latitude=" + wx.lat + "&longitude=" + wx.lon
                        + "&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=1'"];
                    now.running = true;
                } catch (e) {}
            }
        }
    }
    Process {
        id: now
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    wx.temp = Math.round(j.current.temperature_2m); wx.code = j.current.weather_code; wx.day = j.current.is_day === 1;
                    wx.high = Math.round(j.daily.temperature_2m_max[0]); wx.low = Math.round(j.daily.temperature_2m_min[0]);
                    wx.ok = true;
                } catch (e) {}
            }
        }
    }
}
