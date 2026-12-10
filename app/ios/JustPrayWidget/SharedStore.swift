import Foundation

/// ข้อมูลที่แอปกับวิดเจ็ตใช้ร่วมกัน ผ่าน App Group (อยู่ในเครื่องเท่านั้น)
enum SharedStore {
    static let groupID = "group.com.samurun.timetopray"
    static let defaults = UserDefaults(suiteName: groupID) ?? .standard

    struct Config {
        var latitude: Double
        var longitude: Double
        var method: CalcMethod
        var madhab: AsrMadhab
        /// นาทีที่เลื่อนของแต่ละเวลา (6 ค่า; ว่าง = ไม่ได้ปรับ)
        var adjust: [Int] = []
    }

    static func save(_ c: Config) {
        defaults.set(c.latitude, forKey: "lat")
        defaults.set(c.longitude, forKey: "lng")
        defaults.set(c.method.rawValue, forKey: "method")
        defaults.set(c.madhab.rawValue, forKey: "madhab")
    }

    static func load() -> Config? {
        guard defaults.object(forKey: "lat") != nil else { return nil }
        return Config(latitude: defaults.double(forKey: "lat"),
                      longitude: defaults.double(forKey: "lng"),
                      method: CalcMethod(rawValue: defaults.string(forKey: "method") ?? "") ?? .mwl,
                      madhab: AsrMadhab(rawValue: defaults.string(forKey: "madhab") ?? "") ?? .shafii,
                      adjust: defaults.array(forKey: "adjust") as? [Int] ?? [])
    }
}
