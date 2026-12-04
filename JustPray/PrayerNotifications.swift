import Foundation
import UserNotifications

/// แจ้งเตือนเวลาละหมาดแบบ local notification (ทำงานออฟไลน์ ไม่ต้องใช้เซิร์ฟเวอร์)
/// iOS ให้ตั้งล่วงหน้าได้สูงสุด 64 รายการ จึงตั้งไว้ล่วงหน้า 12 วัน (5 เวลา × 12 = 60)
/// และตั้งใหม่ทุกครั้งที่เปิดแอปหรือเปลี่ยนการตั้งค่า
enum PrayerNotifications {
    /// ดัชนีใน PrayerTimes.list ที่แจ้งเตือนได้ (ไม่รวมชุรูก)
    static let prayerIndices = [0, 2, 3, 4, 5]
    static let daysAhead = 12

    static func key(_ i: Int) -> String { "notify_\(i)" }

    static func isEnabled(_ i: Int) -> Bool {
        UserDefaults.standard.object(forKey: key(i)) as? Bool ?? true
    }

    /// ขอสิทธิ์แจ้งเตือน; คืนค่า true ถ้าผู้ใช้อนุญาต
    static func requestPermission() async -> Bool {
        let c = UNUserNotificationCenter.current()
        let s = await c.notificationSettings()
        switch s.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .denied: return false
        default: return (try? await c.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
    }

    static func reschedule(enabled: Bool, latitude: Double, longitude: Double,
                           method: CalcMethod, madhab: AsrMadhab) async {
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        guard enabled else { return }
        let s = await c.notificationSettings()
        guard s.authorizationStatus == .authorized || s.authorizationStatus == .provisional else { return }

        let now = Date()
        let cal = Calendar.current
        for day in 0..<daysAhead {
            guard let date = cal.date(byAdding: .day, value: day, to: now) else { continue }
            let times = PrayerCalc.times(date: date, latitude: latitude, longitude: longitude,
                                         method: method, madhab: madhab).list
            for i in prayerIndices where isEnabled(i) {
                let t = times[i]
                guard t.time > now else { continue }
                let content = UNMutableNotificationContent()
                content.title = String(localized: "ถึงเวลาละหมาด\(t.name)")
                content.body = String(localized: "เวลา \(t.time.formatted(date: .omitted, time: .shortened)) น.")
                content.sound = .default
                let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: t.time)
                let req = UNNotificationRequest(
                    identifier: "prayer-\(day)-\(i)", content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
                try? await c.add(req)
            }
        }
    }
}

/// ให้แสดงแบนเนอร์และเสียงแม้แอปเปิดอยู่
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationDelegate()
    func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification) async
        -> UNNotificationPresentationOptions { [.banner, .sound, .list] }
}
