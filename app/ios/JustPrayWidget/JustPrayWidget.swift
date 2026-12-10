import WidgetKit
import SwiftUI

// วิดเจ็ตหน้าจอโฮม: ละหมาดถัดไป + นับถอยหลัง (คำนวณในเครื่อง ไม่ใช้เน็ต)

private let icons = ["sun.haze.fill", "sunrise.fill", "sun.max.fill", "sun.min.fill", "sunset.fill", "moon.stars.fill"]
private var shortNames: [String] {
    [String(localized: "ซุบฮิ"), String(localized: "ชุรูก"), String(localized: "ซุฮ์ริ"),
     String(localized: "อัศริ"), String(localized: "มัฆริบ"), String(localized: "อิชาอ์")]
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    /// เวลาทั้ง 6 ของวันที่ละหมาดถัดไปอยู่ (nil = ยังไม่มีตำแหน่ง)
    let day: [Date]?
    let nextIndex: Int
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry { sample() }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(entries(from: .now, count: 1).first ?? sample())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let list = entries(from: .now, count: 12)
        completion(Timeline(entries: list, policy: .atEnd))
    }

    /// สร้าง entry ใหม่ทุกครั้งที่ผ่านเวลาละหมาด เพื่อให้วิดเจ็ตเลื่อนไปเวลาถัดไปเอง
    private func entries(from start: Date, count: Int) -> [PrayerEntry] {
        guard let c = SharedStore.load() else {
            return [PrayerEntry(date: start, day: nil, nextIndex: 0)]
        }
        func times(_ d: Date) -> [Date] {
            PrayerCalc.times(date: d, latitude: c.latitude, longitude: c.longitude,
                             method: c.method, madhab: c.madhab).list.enumerated().map { i, p in
                p.time.addingTimeInterval(c.adjust.indices.contains(i) ? Double(c.adjust[i]) * 60 : 0)
            }
        }
        var result: [PrayerEntry] = []
        var cursor = start
        var dayOffset = 0
        while result.count < count && dayOffset < 4 {
            let dayDate = Calendar.current.date(byAdding: .day, value: dayOffset, to: start)!
            let day = times(dayDate)
            for i in day.indices where i != 1 && day[i] > cursor {
                result.append(PrayerEntry(date: cursor, day: day, nextIndex: i))
                cursor = day[i]
                if result.count >= count { break }
            }
            dayOffset += 1
        }
        return result
    }

    private func sample() -> PrayerEntry {
        let base = Calendar.current.startOfDay(for: .now)
        let hours: [Double] = [5.2, 6.45, 12.15, 15.4, 17.8, 19.0]
        return PrayerEntry(date: .now, day: hours.map { base.addingTimeInterval($0 * 3600) }, nextIndex: 4)
    }
}

struct JustPrayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        if let day = entry.day {
            switch family {
            case .systemMedium: medium(day)
            default: small(day)
            }
        } else {
            VStack(spacing: 6) {
                Image(systemName: "location.slash").font(.title2).foregroundStyle(.secondary)
                Text("เปิดแอปเพื่อหาตำแหน่ง").font(.caption).multilineTextAlignment(.center)
            }
        }
    }

    private func small(_ day: [Date]) -> some View {
        let i = entry.nextIndex
        return VStack(alignment: .leading, spacing: 2) {
            Label(shortNames[i], systemImage: icons[i])
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tint)
            Spacer(minLength: 0)
            Text(day[i], style: .time)
                .font(.system(size: 38, weight: .semibold))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(day[i], style: .relative)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("ละหมาดถัดไป \(shortNames[i])")
    }

    private func medium(_ day: [Date]) -> some View {
        HStack(spacing: 16) {
            small(day)
            VStack(alignment: .leading, spacing: 3) {
                ForEach([0, 2, 3, 4, 5], id: \.self) { i in
                    HStack {
                        Text(shortNames[i])
                        Spacer()
                        Text(day[i], style: .time).monospacedDigit()
                    }
                    .font(.footnote.weight(i == entry.nextIndex ? .semibold : .regular))
                    .foregroundStyle(i == entry.nextIndex ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

@main
struct JustPrayWidget: Widget {
    var body: some WidgetConfiguration {
        // kind คงไว้เป็นค่าเดิม เพื่อไม่ให้วิดเจ็ตที่วางไว้บนหน้าโฮมหายตอนอัปเดต
        StaticConfiguration(kind: "PrayerWidget", provider: Provider()) { entry in
            JustPrayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
                .tint(Color("AccentColor"))
        }
        .configurationDisplayName("ละหมาดถัดไป")
        .description("แสดงเวลาละหมาดถัดไปพร้อมนับถอยหลัง")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) { JustPrayWidget() } timeline: {
    PrayerEntry(date: .now, day: (0..<6).map { Date.now.addingTimeInterval(Double($0) * 3600) }, nextIndex: 4)
}
