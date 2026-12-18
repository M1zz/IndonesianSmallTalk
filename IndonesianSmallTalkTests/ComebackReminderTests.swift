import XCTest
@testable import IndonesianSmallTalk

/// 오늘의 한마디 알림 — 오늘 그 시각이 지났으면 내일, 이웃한 날은 다른 문장.
final class ComebackReminderTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return c
    }

    func testNextFireIsTodayOrTomorrow() {
        let early = calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 7))!
        let late = calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 9))!
        XCTAssertEqual(ComebackReminder.nextFire(after: early, minutes: 8 * 60, calendar: calendar),
                       calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 8)))
        XCTAssertEqual(ComebackReminder.nextFire(after: late, minutes: 8 * 60, calendar: calendar),
                       calendar.date(from: DateComponents(year: 2026, month: 12, day: 19, hour: 8)))
    }

    func testNeighbouringDaysGetDifferentPhrases() {
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 8))!
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let a = ComebackReminder.index(for: today, count: 120, calendar: calendar)
        let b = ComebackReminder.index(for: tomorrow, count: 120, calendar: calendar)
        XCTAssertNotEqual(a, b)
        XCTAssertTrue((0..<120).contains(a) && (0..<120).contains(b))
        XCTAssertEqual(ComebackReminder.index(for: today, count: 0, calendar: calendar), 0)
    }
}
