import XCTest

/// 앱을 각 언어로 켜서 주요 화면을 돌며 번역 안 된 글 · 키 그대로 · 죽음을 잡는다.
/// 문구가 아니라 자리 · 식별자로 찾는다. 배우는 언어는 인도네시아어(콘텐츠 문장은 인도네시아어가 정상).
final class QALocalizationTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    func testKorean() { tour(lang: "ko", locale: "ko_KR") }
    func testEnglishUS() { tour(lang: "en-US", locale: "en_US") }

    private var problems: [String] = []

    private func check(_ app: XCUIApplication, _ screen: String, lang: String) {
        XCTAssertEqual(app.state, .runningForeground, "[\(lang)] \(screen) 에서 앱이 꺼짐")
        // 친구가 공유한 시나리오는 사용자가 쓴 글이라 앱 번역 대상이 아니다 — 그 카드의 글은 뺀다.
        let shared = app.buttons.matching(NSPredicate(format: "label CONTAINS '친구가 공유' OR label CONTAINS 'Shared by a friend'")).allElementsBoundByIndex
        let userText = Set(shared.flatMap { $0.label.components(separatedBy: ", ") } + shared.map(\.label))
        let labels = Set(app.visibleLabels()).subtracting(userText)
        let hangul = try! NSRegularExpression(pattern: "[가-힣]")
        let key = try! NSRegularExpression(pattern: "^[a-z][a-zA-Z0-9]*([._][a-zA-Z0-9]+)+$")
        for l in labels {
            let r = NSRange(l.startIndex..., in: l)
            if lang != "ko", hangul.firstMatch(in: l, range: r) != nil {
                problems.append("[\(lang)] \(screen): 한글 — \(l.prefix(80))")
            }
            if key.firstMatch(in: l, range: r) != nil, !l.contains(" ") {
                problems.append("[\(lang)] \(screen): 키 그대로? — \(l)")
            }
        }
        QA.shot(app, "\(lang)-\(screen)", self)
    }

    private func tour(lang: String, locale: String) {
        let app = QA.app(lang: lang, locale: locale)
        app.launch()
        // 온보딩: 오른쪽 위 첫 단추(건너뛰기 · Skip)
        let skip = app.buttons.matching(NSPredicate(format: "label IN {'건너뛰기', 'Skip'}")).firstMatch
        if skip.waitForExistence(timeout: 5) { QA.shot(app, "\(lang)-onboarding", self); check(app, "onboarding", lang: lang); skip.tap() }
        sleep(2)
        check(app, "home", lang: lang)
        // 연습 도구 쪽까지 내려가며
        for i in 1...3 { app.swipeUp(); sleep(1); check(app, "home-scroll\(i)", lang: lang) }
        app.swipeDown(); app.swipeDown(); app.swipeDown()

        // 대화 하나 열기
        let scen = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '🌅,'")).firstMatch
        app.scrollTo(scen, max: 12)
        if scen.exists { scen.tap(); sleep(2); check(app, "scenario", lang: lang); _ = app.closeTop() }
        else { XCTFail("[\(lang)] 기본 시나리오 카드를 못 찾음") }
        sleep(1)

        for (i, name) in [(1, "expressions"), (2, "keyboard"), (3, "commute")] {
            let t = app.tab(i)
            XCTAssertTrue(t.exists, "[\(lang)] 탭 \(i) 없음")
            if t.exists { t.tap(); sleep(2); check(app, name, lang: lang) }
            if name == "expressions" {
                let add = app.buttons.matching(identifier: "plus").allElementsBoundByIndex.first { $0.frame.minY < 120 }
                if let add { add.tap(); sleep(2); check(app, "add-expression", lang: lang); _ = app.closeTop(); sleep(1) }
            }
            if name == "commute" {
                if app.buttons.matching(NSPredicate(format: "label IN {'닫기','Close'}")).firstMatch.exists { _ = app.closeTop() }
                app.swipeUp(); sleep(1); check(app, "commute-scroll", lang: lang); app.swipeDown()
            }
        }
        app.tab(0).tap(); sleep(1)
        // 설정
        XCTAssertTrue(app.gear.waitForExistence(timeout: 5))
        app.gear.tap(); sleep(2)
        check(app, "settings", lang: lang)
        app.swipeUp(); sleep(1); check(app, "settings-scroll", lang: lang)
        app.terminate()

        if !problems.isEmpty {
            let uniq = Array(Set(problems)).sorted()
            print("=== I18N \(lang) ===\n" + uniq.joined(separator: "\n") + "\n=== END I18N ===")
            XCTFail("[\(lang)] 번역 문제 \(uniq.count)건:\n" + uniq.prefix(30).joined(separator: "\n"))
        }
    }
}
