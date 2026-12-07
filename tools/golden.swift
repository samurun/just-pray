import Foundation

// Writes reference answers from the Swift PrayerCalc so the Dart port can be checked against it.
// usage: cp tools/golden.swift /tmp/main.swift && swiftc -o /tmp/golden /tmp/main.swift Shared/PrayerCalc.swift && /tmp/golden > app/test/golden.json

struct City { let name: String; let lat: Double; let lng: Double; let offsetHours: Double }

let cities = [
    City(name: "Bangkok", lat: 13.7563, lng: 100.5018, offsetHours: 7),
    City(name: "Kuala Lumpur", lat: 3.139, lng: 101.6869, offsetHours: 8),
    City(name: "Jakarta", lat: -6.2088, lng: 106.8456, offsetHours: 7),
    City(name: "Makkah", lat: 21.4225, lng: 39.8262, offsetHours: 3),
    City(name: "London", lat: 51.5074, lng: -0.1278, offsetHours: 0),
    City(name: "New York", lat: 40.7128, lng: -74.006, offsetHours: -5),
    City(name: "Oslo", lat: 59.9139, lng: 10.7522, offsetHours: 1),
    City(name: "Sydney", lat: -33.8688, lng: 151.2093, offsetHours: 10),
]
let days = [(2026, 1, 15), (2026, 6, 21), (2026, 12, 4)]
let methodIds: [CalcMethod: String] = [.mwl: "mwl", .singapore: "singapore", .egypt: "egypt",
                                       .karachi: "karachi", .ummAlQura: "ummAlQura", .isna: "isna"]
let madhabIds: [AsrMadhab: String] = [.shafii: "shafii", .hanafi: "hanafi"]

var cases: [[String: Any]] = []
for city in cities {
    let tz = TimeZone(secondsFromGMT: Int(city.offsetHours * 3600))!
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = tz
    for (y, m, d) in days {
        let noon = cal.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
        for method in CalcMethod.allCases {
            for madhab in AsrMadhab.allCases {
                let t = PrayerCalc.times(date: noon, latitude: city.lat, longitude: city.lng,
                                         timeZone: tz, method: method, madhab: madhab)
                cases.append([
                    "city": city.name, "lat": city.lat, "lng": city.lng, "offsetHours": city.offsetHours,
                    "date": String(format: "%04d-%02d-%02d", y, m, d),
                    "method": methodIds[method]!, "madhab": madhabIds[madhab]!,
                    "times": [t.fajr, t.sunrise, t.dhuhr, t.asr, t.maghrib, t.isha]
                        .map { Int($0.timeIntervalSince1970) },
                ])
            }
        }
    }
}
let qibla = cities.map { c -> [String: Any] in
    ["city": c.name, "lat": c.lat, "lng": c.lng,
     "bearing": PrayerCalc.qiblaBearing(latitude: c.lat, longitude: c.lng),
     "distanceKm": PrayerCalc.distanceToKaaba(latitude: c.lat, longitude: c.lng)]
}
let out: [String: Any] = ["times": cases, "qibla": qibla]
let data = try! JSONSerialization.data(withJSONObject: out, options: [.prettyPrinted, .sortedKeys])
print(String(data: data, encoding: .utf8)!)
