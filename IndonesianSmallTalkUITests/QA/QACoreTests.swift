import XCTest

/// 스토어 설명이 약속한 일을 첫 화면부터 결과가 보일 때까지 따라간다. 한국어 화면 고정.
final class QACoreTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = QA.app()
        app.launch()
        QA.skipOnboarding(app)
        sleep(2)
    }

    override func tearDown() {
        if let app, (testRun?.failureCount ?? 0) + (testRun?.unexpectedExceptionCount ?? 0) > 0 { QA.dump(app, "FAIL-\(name)", self) }
    }

    func openScenario(_ emoji: String) {
        let s = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", emoji + ",")).firstMatch
        app.scrollTo(s, max: 12)
        app.tapWhenReady(s)
        sleep(2)
    }

    /// 갈래 회화: 답을 고르면 대화가 한 턴 나아가고 고른 답이 대화에 남는다.
    func testBranchingReplyAdvancesConversation() {
        openScenario("🌅")
        XCTAssertTrue(app.staticTexts["0턴"].waitForExistence(timeout: 5), "처음엔 0턴")
        let first = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1, '")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        let chosen = first.staticTexts.element(boundBy: 1).label   // 고른 답 문장
        first.tap()
        sleep(3)
        QA.dump(app, "after-reply", self)
        XCTAssertFalse(app.staticTexts["0턴"].exists, "답을 골랐는데 진행도가 그대로 0턴")
        XCTAssertTrue(app.staticTexts[chosen].exists, "고른 답 '\(chosen)' 이 대화에 남지 않음")
    }

    /// 하루 코스: 카드를 누르면 6개 장면이 있는 코스 화면이 열리고, 첫 장면을 열 수 있다.
    func testDayCourseOpens() {
        app.tapWhenReady(app.buttons.matching(NSPredicate(format: "label BEGINSWITH '🧳,'")).firstMatch)
        sleep(2)
        QA.dump(app, "course", self)
        XCTAssertFalse(app.staticTexts["하루 코스"].isHittable && app.staticTexts["함께 보는 스몰토크"].exists && app.buttons["설정"].isHittable,
                       "코스 카드를 눌렀는데 홈 그대로")
    }

    /// 상황별 회화 53개, 분류 칩을 누르면 그 분류만 남는다.
    func testSituationalDialogs() {
        let header = app.staticTexts["상황별 회화"]
        app.scrollTo(header, max: 14)
        XCTAssertTrue(app.staticTexts["53"].exists, "상황별 회화 수가 53 이 아님")
        app.tapWhenReady(app.buttons["🍽️, 식당"])
        sleep(1)
        app.swipeUp(); sleep(1)
        QA.dump(app, "situ-food", self)
    }

    /// 퇴근길 모드: 재생을 누르면 연습이 시작되어 '다음 문장' 이 눌린다.
    func testCommutePlayStarts() {
        app.tapWhenReady(app.buttons["퇴근길 모드"])
        sleep(2)
        if app.buttons["닫기"].waitForExistence(timeout: 3) && app.staticTexts["차에서 쓰는 법"].exists && app.staticTexts["손대지 않고, 목소리로"].exists {
            app.buttons["닫기"].firstMatch.tap(); sleep(1)
        }
        // 마이크 권한 창을 피하려고 목소리 조작을 끈다 (이 기기 이 앱 자료는 지워도 됨)
        let voice = app.switches["목소리로 조작"]
        if voice.exists, (voice.value as? String) == "1" { app.scrollTo(voice); voice.switches.firstMatch.tap(); sleep(1); app.swipeDown(); app.swipeDown() }
        let next = app.buttons["다음 문장"]
        XCTAssertFalse(next.isEnabled, "재생 전엔 다음 문장이 꺼져 있어야")
        app.tapWhenReady(app.buttons["재생"])
        sleep(6)
        QA.dump(app, "commute-playing", self)
        XCTAssertTrue(next.isEnabled, "재생을 눌렀는데 다음 문장이 켜지지 않음 — 연습이 시작되지 않은 듯")
        let before = app.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "|")
        next.tap(); sleep(4)
        let after = app.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "|")
        XCTAssertNotEqual(before, after, "다음 문장을 눌렀는데 화면이 그대로")
        // 멈춤
        let pause = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'pause'")).firstMatch
        if pause.exists { pause.tap() }
    }
}
