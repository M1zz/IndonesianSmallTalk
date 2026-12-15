import XCTest

/// 만든 것 · 고친 것 · 지운 것 · 바꾼 설정이 앱을 강제로 끄고 다시 켠 뒤에도 남는가.
final class QAPersistenceTests: XCTestCase {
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

    /// 내 표현을 만들면 다시 켠 뒤에도 내 표현 · 키보드 탭에 있고, 지우면 다시 켠 뒤에도 없다.
    func testExpressionCreateRelaunchDelete() {
        let phrase = "Sampai jumpa QA\(Int.random(in: 100...999))"
        app.tapWhenReady(app.buttons["내 표현"])
        app.tapWhenReady(app.buttons["표현 추가"])
        let fields = app.textFields
        XCTAssertTrue(fields.firstMatch.waitForExistence(timeout: 5))
        fields.element(boundBy: 0).tap(); fields.element(boundBy: 0).typeText(phrase)
        fields.element(boundBy: 1).tap(); fields.element(boundBy: 1).typeText("QA 다음에 봐요")
        app.tapWhenReady(app.buttons["저장"])
        sleep(2)
        XCTAssertTrue(app.staticTexts[phrase].waitForExistence(timeout: 5), "저장 직후 목록에 없음")

        app.relaunch()
        app.tapWhenReady(app.buttons["내 표현"])
        XCTAssertTrue(app.staticTexts[phrase].waitForExistence(timeout: 5), "다시 켠 뒤 내 표현 목록에 없음")
        app.tapWhenReady(app.buttons["키보드"])
        XCTAssertTrue(app.any(phrase).waitForExistence(timeout: 5), "키보드 탭에 새 표현이 없음")

        // 지우기
        app.tapWhenReady(app.buttons["내 표현"])
        let row = app.staticTexts[phrase]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.swipeLeft(); sleep(1)
        QA.dump(app, "expr-swipe", self)
        let del = app.buttons.matching(NSPredicate(format: "label IN {'삭제', 'Delete'}")).firstMatch
        if del.waitForExistence(timeout: 3) { del.tap() } else {
            row.press(forDuration: 1.2); sleep(1); QA.dump(app, "expr-menu", self)
            app.tapWhenReady(app.btn("삭제"))
        }
        sleep(1)
        let confirm = app.buttons.matching(NSPredicate(format: "label == '삭제'")).firstMatch
        if confirm.waitForExistence(timeout: 2) { confirm.tap() }
        sleep(2)
        XCTAssertFalse(app.staticTexts[phrase].exists, "지웠는데 목록에 남음")
        app.relaunch()
        app.tapWhenReady(app.buttons["내 표현"])
        sleep(2)
        XCTAssertFalse(app.staticTexts[phrase].exists, "지운 표현이 다시 켠 뒤 되살아남")
    }

    /// 배우는 언어를 바꾸면 다시 켠 뒤에도 그 언어다. 끝나면 인도네시아어로 되돌린다.
    func testLearningLanguageSwitchPersists() {
        func openLangPicker() {
            app.tapWhenReady(app.buttons["설정"])
            app.tapWhenReady(app.btn("배우는 언어"), timeout: 10)
            sleep(2)
        }
        openLangPicker()
        QA.dump(app, "lang-picker", self)
        app.tapWhenReady(app.btn("일본어"))
        app.tapWhenReady(app.buttons["바꾸기"])
        sleep(3)
        QA.dump(app, "lang-after-pick", self)
        app.relaunch()
        app.tapWhenReady(app.buttons["설정"])
        let row = app.btn("배우는 언어")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("일본어"), "다시 켠 뒤 배우는 언어가 일본어가 아님: \(row.label)")
        row.tap(); sleep(2)
        app.tapWhenReady(app.btn("인도네시아어"))
        app.tapWhenReady(app.buttons["바꾸기"])
        sleep(2)
    }

    /// 퇴근길 모드 설정 스위치가 다시 켠 뒤에도 남는다. 끝나면 되돌린다.
    func testCommuteSettingPersists() {
        app.tapWhenReady(app.buttons["퇴근길 모드"])
        sleep(2)
        if app.staticTexts["손대지 않고, 목소리로"].exists { app.buttons["닫기"].firstMatch.tap(); sleep(1) }
        let sw = app.switches["정답을 한 번 더 듣기"]
        app.scrollTo(sw)
        let before = sw.value as? String
        sw.switches.firstMatch.tap(); sleep(1)
        XCTAssertNotEqual(sw.value as? String, before, "스위치가 바뀌지 않음")
        app.relaunch()
        app.tapWhenReady(app.buttons["퇴근길 모드"]); sleep(2)
        let sw2 = app.switches["정답을 한 번 더 듣기"]
        app.scrollTo(sw2)
        XCTAssertNotEqual(sw2.value as? String, before, "다시 켠 뒤 설정이 원래대로 돌아감")
        sw2.switches.firstMatch.tap()
    }
}
