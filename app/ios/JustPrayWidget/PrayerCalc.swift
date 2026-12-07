import Foundation

// คำนวณเวลาละหมาดและทิศกิบลัตแบบออฟไลน์ 100% (ใช้สูตรดาราศาสตร์ ไม่ต้องใช้เน็ต)

enum CalcMethod: String, CaseIterable, Identifiable {
    case mwl = "Muslim World League"
    case singapore = "สิงคโปร์/มาเลเซีย (JAKIM)"
    case egypt = "Egyptian"
    case karachi = "Karachi"
    case ummAlQura = "Umm al-Qura (มักกะฮ์)"
    case isna = "ISNA (อเมริกาเหนือ)"

    var id: String { rawValue }
    /// ชื่อที่แสดงตามภาษาของเครื่อง (rawValue ใช้เป็นค่าที่บันทึกไว้ จึงห้ามเปลี่ยน)
    var title: String { String(localized: String.LocalizationValue(rawValue)) }

    /// มุมดวงอาทิตย์ใต้ขอบฟ้าของฟัจร์ และอิชาอ์ (ถ้า ishaMinutes != nil ใช้นาทีหลังมัฆริบแทน)
    var fajrAngle: Double {
        switch self {
        case .mwl: 18; case .singapore: 20; case .egypt: 19.5
        case .karachi: 18; case .ummAlQura: 18.5; case .isna: 15
        }
    }
    var ishaAngle: Double {
        switch self {
        case .mwl: 17; case .singapore: 18; case .egypt: 17.5
        case .karachi: 18; case .ummAlQura: 0; case .isna: 15
        }
    }
    var ishaMinutes: Double? { self == .ummAlQura ? 90 : nil }
}

enum AsrMadhab: String, CaseIterable, Identifiable {
    case shafii = "ชาฟิอี (มาตรฐาน)"
    case hanafi = "ฮะนะฟี"
    var id: String { rawValue }
    var title: String { String(localized: String.LocalizationValue(rawValue)) }
    var shadowFactor: Double { self == .shafii ? 1 : 2 }
}

struct PrayerTimes {
    let fajr, sunrise, dhuhr, asr, maghrib, isha: Date

    var list: [(name: String, time: Date)] {
        [(String(localized: "ซุบฮิ (ฟัจร์)"), fajr), (String(localized: "ชุรูก (ตะวันขึ้น)"), sunrise),
         (String(localized: "ซุฮ์ริ"), dhuhr), (String(localized: "อัศริ"), asr),
         (String(localized: "มัฆริบ"), maghrib), (String(localized: "อิชาอ์"), isha)]
    }
}

enum PrayerCalc {
    private static func rad(_ d: Double) -> Double { d * .pi / 180 }
    private static func deg(_ r: Double) -> Double { r * 180 / .pi }
    private static func fixAngle(_ a: Double) -> Double { let x = a.truncatingRemainder(dividingBy: 360); return x < 0 ? x + 360 : x }
    private static func fixHour(_ h: Double) -> Double { let x = h.truncatingRemainder(dividingBy: 24); return x < 0 ? x + 24 : x }

    /// ตำแหน่งดวงอาทิตย์: (declination องศา, equation of time ชั่วโมง)
    private static func sunPosition(jd: Double) -> (dec: Double, eqt: Double) {
        let d = jd - 2451545.0
        let g = fixAngle(357.529 + 0.98560028 * d)
        let q = fixAngle(280.459 + 0.98564736 * d)
        let l = fixAngle(q + 1.915 * sin(rad(g)) + 0.020 * sin(rad(2 * g)))
        let e = 23.439 - 0.00000036 * d
        let ra = fixHour(deg(atan2(cos(rad(e)) * sin(rad(l)), cos(rad(l)))) / 15)
        let dec = deg(asin(sin(rad(e)) * sin(rad(l))))
        var eqt = q / 15 - ra
        eqt -= 24 * (eqt / 24).rounded()
        return (dec, eqt)
    }

    private static func julianDate(year: Int, month: Int, day: Int) -> Double {
        var y = year, m = month
        if m <= 2 { y -= 1; m += 12 }
        let a = Double(y / 100)
        let b = 2 - a + floor(a / 4)
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + Double(day) + b - 1524.5
    }

    static func times(date: Date, latitude lat: Double, longitude lng: Double,
                      timeZone: TimeZone = .current,
                      method: CalcMethod = .mwl, madhab: AsrMadhab = .shafii) -> PrayerTimes {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        let jd = julianDate(year: c.year!, month: c.month!, day: c.day!) - lng / (15 * 24)
        let tz = Double(timeZone.secondsFromGMT(for: date)) / 3600

        // เวลาเที่ยงตรง (ชั่วโมง local) ณ เวลาประมาณ t (เศษส่วนของวัน)
        func midDay(_ t: Double) -> Double { fixHour(12 - sunPosition(jd: jd + t).eqt) }
        // เวลาที่ดวงอาทิตย์อยู่ที่มุม angle ใต้ขอบฟ้า, ccw = ก่อนเที่ยง
        func sunAngleTime(_ angle: Double, _ t: Double, ccw: Bool) -> Double {
            let dec = sunPosition(jd: jd + t).dec
            let noon = midDay(t)
            let v = (-sin(rad(angle)) - sin(rad(dec)) * sin(rad(lat))) / (cos(rad(dec)) * cos(rad(lat)))
            let h = deg(acos(min(1, max(-1, v)))) / 15
            return noon + (ccw ? -h : h)
        }
        func asrTime(_ factor: Double, _ t: Double) -> Double {
            let dec = sunPosition(jd: jd + t).dec
            let angle = -deg(atan(1 / (factor + tan(rad(abs(lat - dec))))))
            return sunAngleTime(angle, t, ccw: false)
        }

        // ประมาณค่าเริ่มต้น แล้วคำนวณซ้ำเพื่อความแม่นยำ
        var t: [Double] = [5, 6, 12, 13, 18, 18].map { $0 / 24 }
        var r = [Double](repeating: 0, count: 6)
        for _ in 0..<2 {
            r[0] = sunAngleTime(method.fajrAngle, t[0], ccw: true)
            r[1] = sunAngleTime(0.833, t[1], ccw: true)
            r[2] = midDay(t[2])
            r[3] = asrTime(madhab.shadowFactor, t[3])
            r[4] = sunAngleTime(0.833, t[4], ccw: false)
            r[5] = method.ishaMinutes == nil ? sunAngleTime(method.ishaAngle, t[5], ccw: false) : r[4]
            t = r.map { $0 / 24 }
        }
        // แปลงจากเวลาสุริยะ (UTC ตามลองจิจูด) เป็นเวลาท้องถิ่น
        r = r.map { $0 + tz - lng / 15 }
        if let m = method.ishaMinutes { r[5] = r[4] + m / 60 }
        r[2] += 1.0 / 60   // ซุฮ์ริ: เผื่อ 1 นาทีหลังตะวันคล้อย (ตามธรรมเนียม)

        let start = cal.startOfDay(for: date)
        let d = r.map { start.addingTimeInterval(($0 * 3600).rounded()) }
        return PrayerTimes(fajr: d[0], sunrise: d[1], dhuhr: d[2], asr: d[3], maghrib: d[4], isha: d[5])
    }

    /// ทิศกิบลัต (องศาจากทิศเหนือจริง ตามเข็มนาฬิกา)
    static func qiblaBearing(latitude: Double, longitude: Double) -> Double {
        let kLat = rad(21.4225), kLng = rad(39.8262)
        let lat = rad(latitude), dLng = kLng - rad(longitude)
        let b = atan2(sin(dLng), cos(lat) * tan(kLat) - sin(lat) * cos(dLng))
        return fixAngle(deg(b))
    }

    /// ระยะทางถึงกะอ์บะฮ์ (กม.)
    static func distanceToKaaba(latitude: Double, longitude: Double) -> Double {
        let r = 6371.0
        let p1 = rad(latitude), p2 = rad(21.4225)
        let dp = p2 - p1, dl = rad(39.8262 - longitude)
        let a = sin(dp/2)*sin(dp/2) + cos(p1)*cos(p2)*sin(dl/2)*sin(dl/2)
        return 2 * r * atan2(sqrt(a), sqrt(1 - a))
    }
}
