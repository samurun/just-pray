import SwiftUI
import UserNotifications
import WidgetKit

// ออกแบบตาม Apple Human Interface Guidelines: คอมโพเนนต์มาตรฐาน, SF + Dynamic Type,
// สีระบบ/AccentColor, โหมดสว่าง/มืด, VoiceOver และ Reduce Motion

@main
struct JustPrayApp: App {
    init() { UNUserNotificationCenter.current().delegate = NotificationDelegate.shared }
    var body: some Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    @StateObject private var loc = LocationManager()
    @AppStorage("method") private var methodRaw = CalcMethod.mwl.rawValue
    @AppStorage("madhab") private var madhabRaw = AsrMadhab.shafii.rawValue
    @AppStorage("notify") private var notify = false
    @AppStorage("notify_0") private var n0 = true
    @AppStorage("notify_2") private var n2 = true
    @AppStorage("notify_3") private var n3 = true
    @AppStorage("notify_4") private var n4 = true
    @AppStorage("notify_5") private var n5 = true
    @Environment(\.scenePhase) private var scenePhase
    @State private var refresh = 0

    /// เปลี่ยนเมื่อใดก็ตามที่ต้องตั้งแจ้งเตือนใหม่
    private var scheduleKey: String {
        let c = loc.coordinate
        return [notify, n0, n2, n3, n4, n5].map { $0 ? "1" : "0" }.joined()
            + methodRaw + madhabRaw + "\(refresh)"
            + String(format: "%.2f,%.2f", c?.latitude ?? 0, c?.longitude ?? 0)
    }

    var body: some View {
        TabView {
            Tab("เวลาละหมาด", systemImage: "clock") {
                NavigationStack { TimesView(loc: loc, method: method, madhab: madhab) }
            }
            Tab("กิบลัต", systemImage: "location.north.line") {
                NavigationStack { QiblaView(loc: loc) }
            }
            Tab("ตั้งค่า", systemImage: "gearshape") {
                NavigationStack { SettingsView(methodRaw: $methodRaw, madhabRaw: $madhabRaw) }
            }
        }
        .onAppear { loc.start() }
        .onChange(of: scenePhase) { _, p in if p == .active { refresh += 1 } } // เติมแจ้งเตือนวันถัดไปทุกครั้งที่เปิดแอป
        .task(id: scheduleKey) {
            guard let c = loc.coordinate else { return }
            // ส่งตำแหน่งและการตั้งค่าให้วิดเจ็ต แล้วสั่งให้วิดเจ็ตคำนวณใหม่
            SharedStore.save(.init(latitude: c.latitude, longitude: c.longitude, method: method, madhab: madhab))
            WidgetCenter.shared.reloadAllTimelines()
            await PrayerNotifications.reschedule(enabled: notify, latitude: c.latitude, longitude: c.longitude,
                                                 method: method, madhab: madhab)
        }
    }

    private var method: CalcMethod { CalcMethod(rawValue: methodRaw) ?? .mwl }
    private var madhab: AsrMadhab { AsrMadhab(rawValue: madhabRaw) ?? .shafii }
}

// MARK: - Prayer times

private let prayerIcons = ["sun.haze", "sunrise", "sun.max", "sun.min", "sunset", "moon.stars"]
private let iconColors: [Color] = [.indigo, .orange, .yellow, .orange, .pink, .indigo]

struct TimesView: View {
    @ObservedObject var loc: LocationManager
    let method: CalcMethod
    let madhab: AsrMadhab
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize: CGFloat = 64

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            if let c = loc.coordinate {
                content(now: ctx.date, lat: c.latitude, lng: c.longitude)
            } else {
                ContentUnavailableView("กำลังหาตำแหน่ง", systemImage: "location.circle",
                    description: Text("แอปใช้ GPS ในเครื่อง ไม่ต้องใช้อินเทอร์เน็ต"))
            }
        }
        .navigationTitle("เวลาละหมาด")
    }

    @ViewBuilder
    private func content(now: Date, lat: Double, lng: Double) -> some View {
        let list = PrayerCalc.times(date: now, latitude: lat, longitude: lng, method: method, madhab: madhab).list
        let tomorrow = PrayerCalc.times(date: now.addingTimeInterval(86_400), latitude: lat, longitude: lng,
                                        method: method, madhab: madhab).list
        let nextIdx = list.indices.first { $0 != 1 && list[$0].time > now }
        let next = nextIdx.map { list[$0] } ?? tomorrow[0]
        let nextIcon = nextIdx ?? 0

        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label(next.name, systemImage: prayerIcons[nextIcon])
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Text(next.time.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: heroSize, weight: .semibold))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .monospacedDigit()
                    Text(countdown(to: next.time, now: now))
                        .font(.title3.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.tint)
                        .contentTransition(.numericText())
                }
                .padding(.vertical, 8)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("ละหมาดถัดไป \(next.name)")
                .accessibilityValue("เวลา \(next.time.formatted(date: .omitted, time: .shortened)), \(countdown(to: next.time, now: now))")
                .accessibilityAddTraits(.updatesFrequently)
            } header: {
                Text("ถัดไป")
            }

            Section {
                ForEach(list.indices, id: \.self) { i in
                    let passed = list[i].time <= now
                    LabeledContent {
                        Text(list[i].time.formatted(date: .omitted, time: .shortened))
                            .monospacedDigit()
                            .fontWeight(i == nextIdx ? .semibold : .regular)
                            .foregroundStyle(i == nextIdx ? AnyShapeStyle(.tint) : AnyShapeStyle(passed ? .secondary : .primary))
                    } label: {
                        Label {
                            Text(list[i].name)
                                .fontWeight(i == nextIdx ? .semibold : .regular)
                                .foregroundStyle(passed && i != nextIdx ? .secondary : .primary)
                        } icon: {
                            Image(systemName: prayerIcons[i] + ".fill")
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(iconColors[i])
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(i == nextIdx ? "ถัดไป" : (passed ? "ผ่านแล้ว" : ""))
                }
            } header: {
                Text(now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
            } footer: {
                Text(hijri(now))
            }

            Section {
                LabeledContent("พิกัด", value: String(format: "%.4f, %.4f", lat, lng))
                LabeledContent("วิธีคำนวณ", value: method.title)
            } footer: {
                Label("ทำงานแบบออฟไลน์", systemImage: "wifi.slash")
            }
        }
        .listStyle(.insetGrouped)
        .readableWidth()
    }

    private func countdown(to t: Date, now: Date) -> String {
        let s = max(0, Int(t.timeIntervalSince(now)))
        let h = s / 3600, m = s % 3600 / 60
        return h > 0 ? String(localized: "อีก \(h) ชม. \(m) นาที") : String(localized: "อีก \(m) นาที \(s % 60) วินาที")
    }

    private func hijri(_ d: Date) -> String {
        var f = Date.FormatStyle(date: .long, time: .omitted)
        f.calendar = Calendar(identifier: .islamicUmmAlQura)
        f.locale = .autoupdatingCurrent
        return d.formatted(f)
    }
}

// MARK: - Qibla (สไตล์แอปเข็มทิศของ Apple)

struct QiblaView: View {
    @ObservedObject var loc: LocationManager
    @ScaledMetric(relativeTo: .largeTitle) private var headingSize: CGFloat = 44
    @State private var size: CGSize = .zero

    var body: some View {
        Group {
            if let c = loc.coordinate {
                let qibla = PrayerCalc.qiblaBearing(latitude: c.latitude, longitude: c.longitude)
                let diff = (qibla - loc.heading + 540).truncatingRemainder(dividingBy: 360) - 180
                let aligned = abs(diff) < 3

                let turn = Int(abs(diff))
                let instruction = aligned ? String(localized: "หันตรงกิบลัตแล้ว")
                    : (diff > 0 ? String(localized: "หมุนไปทางขวา \(turn)°") : String(localized: "หมุนไปทางซ้าย \(turn)°"))
                // จอกว้างและเตี้ย (iPhone Duo กางออก) วางหน้าปัดกับข้อมูลเคียงกัน ไม่งั้นหน้าปัดดันข้อมูลตกขอบจอ
                let wide = size.width > size.height && size.width >= 600
                let layout = wide ? AnyLayout(HStackLayout(spacing: 48)) : AnyLayout(VStackLayout(spacing: 28))
                ScrollView {
                layout {
                    CompassDial(heading: loc.heading, qibla: qibla, aligned: aligned)
                        .aspectRatio(1, contentMode: .fit) // ให้เป็นสี่เหลี่ยมจัตุรัสก่อน แล้วค่อยจำกัดความกว้าง
                        .frame(maxWidth: 310)
                        .dynamicTypeSize(...DynamicTypeSize.large) // หน้าปัดมีพื้นที่จำกัด จำกัดขนาดอักษรเหมือนแอปเข็มทิศ
                        .padding(.horizontal, 32)
                        .padding(.top, wide ? 0 : 24)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("เข็มทิศกิบลัต")
                        .accessibilityValue(instruction)
                        .accessibilityAddTraits(.updatesFrequently)

                    VStack(spacing: 28) {
                    VStack(spacing: 4) {
                        Text("\(Int(loc.heading.rounded()) % 360)° \(direction(loc.heading))")
                            .font(.system(size: headingSize, weight: .light))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Label(instruction, systemImage: aligned ? "checkmark.circle.fill" : (diff > 0 ? "arrow.clockwise" : "arrow.counterclockwise"))
                            .font(.headline)
                            .foregroundStyle(aligned ? Color.green : .secondary)
                    }

                    HStack(spacing: 0) {
                        stat("กิบลัต", String(format: "%.0f°", qibla))
                        Divider().frame(height: 36)
                        stat("ระยะทาง", String(localized: "\(Int(PrayerCalc.distanceToKaaba(latitude: c.latitude, longitude: c.longitude).rounded())) กม."))
                    }
                    .padding(.vertical, 12)
                    .accessibilityElement(children: .combine)
                    .background(.regularMaterial, in: .rect(cornerRadius: 16))
                    .padding(.horizontal)

                    if loc.headingAccuracy < 0 || loc.headingAccuracy > 20 {
                        Label("ปรับเทียบเข็มทิศโดยโบกเครื่องเป็นรูปเลข 8", systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                            .padding(.horizontal)
                    }
                    }
                    .frame(maxWidth: wide ? 380 : .infinity)
                }
                .padding(.bottom, wide ? 0 : 24)
                .frame(maxWidth: .infinity, minHeight: wide ? size.height : 0)
                }
                .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
                .sensoryFeedback(.success, trigger: aligned) { _, new in new }
            } else {
                ContentUnavailableView("กำลังหาตำแหน่ง", systemImage: "location.circle")
            }
        }
        .navigationTitle("กิบลัต")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func stat(_ title: LocalizedStringKey, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title3.weight(.semibold)).monospacedDigit()
        }
        .frame(maxWidth: .infinity)
    }

    private func direction(_ h: Double) -> String {
        ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][Int((h + 22.5) / 45) % 8]
    }
}

struct CompassDial: View {
    let heading: Double
    let qibla: Double
    let aligned: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let r = min(geo.size.width, geo.size.height) / 2
            ZStack {
                // หน้าปัด (หมุนตามเครื่อง)
                ZStack {
                    ForEach(0..<180) { i in
                        let major = i % 15 == 0
                        Rectangle()
                            .fill(major ? Color.primary : Color.secondary.opacity(0.6))
                            .frame(width: major ? 2 : 1, height: major ? 14 : 8)
                            .offset(y: -r + (major ? 7 : 4))
                            .rotationEffect(.degrees(Double(i) * 2))
                    }
                    ForEach(Array(stride(from: 0, to: 360, by: 30)), id: \.self) { d in
                        Text("\(d)")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                            .rotationEffect(.degrees(-Double(d) + heading))
                            .offset(y: -r + 28)
                            .rotationEffect(.degrees(Double(d)))
                    }
                    ForEach(0..<4) { i in
                        Text(["N", "E", "S", "W"][i])
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(i == 0 ? Color.red : .primary)
                            .rotationEffect(.degrees(-Double(i) * 90 + heading))
                            .offset(y: -r + 56)
                            .rotationEffect(.degrees(Double(i) * 90))
                    }
                    // ตำแหน่งกิบลัตบนหน้าปัด
                    Image(systemName: "location.north.fill")
                        .font(.title2)
                        .foregroundStyle(aligned ? AnyShapeStyle(Color.green) : AnyShapeStyle(.tint))
                        .offset(y: -r - 18)
                        .rotationEffect(.degrees(qibla))
                }
                .rotationEffect(.degrees(-heading))

                // เส้นแสดงทิศที่เครื่องหันอยู่
                Capsule()
                    .fill(aligned ? Color.green : .primary)
                    .frame(width: 3, height: 34)
                    .offset(y: -r - 4)

                Circle()
                    .fill(aligned ? AnyShapeStyle(Color.green.opacity(0.15)) : AnyShapeStyle(.quaternary))
                    .frame(width: r * 0.62)
                Text("🕋").font(.system(size: r * 0.28))
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .animation(reduceMotion ? nil : .interpolatingSpring(stiffness: 120, damping: 20), value: heading)
        .animation(reduceMotion ? nil : .easeInOut, value: aligned)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @Binding var methodRaw: String
    @Binding var madhabRaw: String
    @AppStorage("notify") private var notify = false
    @State private var denied = false

    private static var names: [String] {
        [String(localized: "ซุบฮิ"), String(localized: "ชุรูก"), String(localized: "ซุฮ์ริ"),
         String(localized: "อัศริ"), String(localized: "มัฆริบ"), String(localized: "อิชาอ์")]
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(get: { notify }, set: { on in
                    guard on else { notify = false; return }
                    Task {
                        let ok = await PrayerNotifications.requestPermission()
                        notify = ok
                        denied = !ok
                    }
                })) {
                    Label("แจ้งเตือนเมื่อถึงเวลา", systemImage: "bell.badge")
                }
                if notify {
                    ForEach(PrayerNotifications.prayerIndices, id: \.self) { i in
                        PrayerToggle(index: i, name: Self.names[i])
                    }
                }
            } header: {
                Text("การแจ้งเตือน")
            } footer: {
                if denied {
                    Text("แอปไม่ได้รับอนุญาตให้แจ้งเตือน เปิดได้ที่ การตั้งค่า › แอป › Just Pray › การแจ้งเตือน")
                        .foregroundStyle(.orange)
                } else {
                    Text("แจ้งเตือนทำงานแม้ปิดแอปและไม่มีเน็ต ตั้งไว้ล่วงหน้า \(PrayerNotifications.daysAhead) วัน และต่ออายุทุกครั้งที่เปิดแอป")
                }
            }
            .animation(.default, value: notify)

            Section {
                Picker("วิธีคำนวณ", selection: $methodRaw) {
                    ForEach(CalcMethod.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("วิธีคำนวณ")
            } footer: {
                Text("เลือกให้ตรงกับตารางเวลาของมัสยิดในพื้นที่")
            }

            Section("เวลาอัศริ") {
                Picker("มัซฮับ", selection: $madhabRaw) {
                    ForEach(AsrMadhab.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            Section {
                Label("ไม่มีโฆษณา ตลอดไป", systemImage: "nosign")
                Label("ไม่ใช้อินเทอร์เน็ต", systemImage: "wifi.slash")
                Label("คำนวณด้วยสูตรดาราศาสตร์ในเครื่อง", systemImage: "function")
                Label("ใช้ GPS และเข็มทิศของ iPhone", systemImage: "location")
                Label("ไม่เก็บหรือส่งข้อมูลใดๆ ออกจากเครื่อง", systemImage: "hand.raised")
            } header: {
                Text("เกี่ยวกับ")
            } footer: {
                Text("เวลาที่แสดงเป็นการคำนวณทางดาราศาสตร์ อาจต่างจากประกาศของมัสยิดหรือหน่วยงานในพื้นที่ได้ 1–3 นาที กรุณายึดตามประกาศในพื้นที่เป็นหลัก ทิศกิบลัตขึ้นกับความแม่นยำของเข็มทิศในเครื่อง ควรอยู่ห่างโลหะและแม่เหล็ก")
            }
        }
        .readableWidth()
        .navigationTitle("ตั้งค่า")
    }
}

struct PrayerToggle: View {
    let index: Int
    let name: String
    @AppStorage private var on: Bool

    init(index: Int, name: String) {
        self.index = index
        self.name = name
        _on = AppStorage(wrappedValue: true, PrayerNotifications.key(index))
    }

    var body: some View { Toggle(name, isOn: $on) }
}

// MARK: - Wide windows

/// บนจอกว้าง (iPhone Duo กางออก) จำกัดความกว้างของรายการให้อ่านง่าย ชื่อกับเวลาไม่ห่างกันจนอ่านคู่กันยาก
/// จอแคบไม่เปลี่ยนอะไร เพราะช่องว่างที่เพิ่มเป็น 0
private struct ReadableWidth: ViewModifier {
    let maxWidth: CGFloat
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .safeAreaPadding(.horizontal, max(0, (width - maxWidth) / 2))
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

extension View {
    func readableWidth(_ maxWidth: CGFloat = 640) -> some View {
        modifier(ReadableWidth(maxWidth: maxWidth))
    }
}
