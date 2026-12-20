import SwiftUI
import UserNotifications

/// 정한 시간에 오늘의 한마디로 다시 부르는 알림 — 기기 안에서만 예약한다(서버 없음). 무료 기능이라 요금제 게이트가 없다.
/// 날마다 다른 문장이라 앞으로 14일을 하루씩 예약한다(64개 한도 안). 앱이 뒤로 갈 때 · 설정이 바뀔 때 다시 채운다.
/// 문장은 지금 배우는 언어의 열 수 있는 장면에서 내가 하는 말이다. 문장이 없으면 보내지 않는다.
enum ComebackReminder {
    static let onKey = "comeback.on"
    /// 자정부터 센 분.
    static let timeKey = "comeback.minutes"
    static let defaultMinutes = 8 * 60
    static let days = 14
    private static let idPrefix = "comeback.day."

    /// 다음에 울릴 시각.
    static func nextFire(after now: Date, minutes: Int, calendar: Calendar = .current) -> Date? {
        calendar.nextDate(after: now, matching: DateComponents(hour: minutes / 60, minute: minutes % 60),
                          matchingPolicy: .nextTime)
    }

    /// 그날의 문장 번호. 날짜만으로 정해져 같은 날은 늘 같은 문장, 이웃한 날은 멀리 떨어진 문장이다.
    static func index(for date: Date, count: Int, calendar: Calendar = .current) -> Int {
        guard count > 0 else { return 0 }
        // era 로 세면 옛 시간대 차이 때문에 자정 직후가 어제로 나온다 — 2001년 첫날부터 센다.
        let day = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0)),
                                          to: calendar.startOfDay(for: date)).day ?? 0
        return (day * 37) % count
    }

    /// 켜져 있으면 앞으로 14일을 다시 채우고, 꺼져 있으면 지운다.
    @MainActor static func refresh() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (0..<days).map { idPrefix + "\($0)" })
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: onKey) else { return }
        let minutes = defaults.object(forKey: timeKey) as? Int ?? defaultMinutes
        let lines = phrases()
        guard !lines.isEmpty, var fire = nextFire(after: .now, minutes: minutes) else { return }

        let calendar = Calendar.current
        for n in 0..<days {
            let line = lines[index(for: fire, count: lines.count)]
            let content = UNMutableNotificationContent()
            content.title = String(localized: "오늘의 한마디")
            content.body = line.meaning.isEmpty ? line.text : "\(line.text)\n\(line.meaning)"
            content.sound = .default
            let when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            center.add(UNNotificationRequest(identifier: idPrefix + "\(n)", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
            guard let next = calendar.date(byAdding: .day, value: 1, to: fire) else { break }
            fire = next
        }
    }

    /// 홈 화면 위젯에 오늘부터 14일의 한마디를 넘긴다 (→ PhraseOfDay.swift). 알림을 켜지 않아도 채운다.
    @MainActor static func refreshWidget(now: Date = .now, calendar: Calendar = .current) {
        let lines = phrases(), today = calendar.startOfDay(for: now)
        PhraseOfDay.save(lines.isEmpty ? [] : (0..<days).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }.map { day in
            let line = lines[index(for: day, count: lines.count)]
            return PhraseOfDay(day: day, text: line.text, meaning: line.meaning, voice: AppLanguage.learning.speechCode)
        })
    }

    /// 배우는 언어로 내가 하는 말 — 같은 문장은 한 번만.
    @MainActor private static func phrases() -> [(text: String, meaning: String)] {
        var seen = Set<String>()
        var out: [(text: String, meaning: String)] = []
        func walk(_ node: ConversationNode) {
            if node.speaker == .me, !node.text.isEmpty, seen.insert(node.text).inserted {
                out.append((node.text, node.meaning))
            }
            node.children.forEach(walk)
        }
        ScenarioLibrary.available(for: AppLanguage.learning).forEach { walk($0.root) }
        return out
    }
}

/// 앱이 앞에 있어도 배너를 보인다. 누르면 앱이 열린다.
final class ComebackReminderDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = ComebackReminderDelegate()

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

/// 설정의 스위치 하나 + 시각. 처음 켤 때 권한을 묻고, 막혀 있으면 설정 앱으로 가는 한 줄을 보인다.
struct ComebackReminderRows: View {
    let title: LocalizedStringKey
    @AppStorage(ComebackReminder.onKey) private var on = false
    @AppStorage(ComebackReminder.timeKey) private var minutes = ComebackReminder.defaultMinutes
    @State private var denied = false

    var body: some View {
        Toggle(title, isOn: $on)
            .onChange(of: on) { _, isOn in
                guard isOn else { return ComebackReminder.refresh() }
                Task {
                    let granted = (try? await UNUserNotificationCenter.current()
                        .requestAuthorization(options: [.alert, .sound])) ?? false
                    denied = !granted
                    if !granted { on = false }
                    ComebackReminder.refresh()
                }
            }
            .task {
                let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                denied = on && status == .denied
            }
        if on {
            DatePicker("시간", selection: time, displayedComponents: .hourAndMinute)
        }
        if denied {
            Button("알림이 꺼져 있어요. 설정에서 켜 주세요.") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            .font(.footnote)
        }
    }

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            ComebackReminder.refresh()
        }
    }
}
