import XCTest

/// 설정의 단추를 하나씩 눌러, 반응이 없는 것 · 죽는 것 · 돌아올 길이 없는 것을 잡는다.
/// 결제 확정 · 바깥 링크(리뷰 · 개인정보 · 지원 페이지 · 피드백 메일)는 누르지 않거나 화면이 뜨는 데까지만 본다.
final class QAButtonsTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    func testSettingsRowsOpenAndReturn() {
        let app = QA.app()
        app.launch(); QA.skipOnboarding(app); sleep(2)
        let rows = ["말문 Plus · Pro", "Pro 선물하기", "개발자 응원하기", "배우는 언어", "Siri와 단축어", "백업 및 복원", "앞으로 만들 기능", "사용 방법 다시 보기"]
        for row in rows {
            if !app.btn("배우는 언어").exists { app.tapWhenReady(app.gear); sleep(2) }
            let b = app.btn(row)
            app.scrollTo(b, max: 4)
            guard b.waitForExistence(timeout: 4) else { XCTFail("설정에 '\(row)' 없음"); continue }
            let before = Set(app.visibleLabels())
            b.tap(); sleep(3)
            XCTAssertEqual(app.state, .runningForeground, "'\(row)' 를 눌렀더니 앱이 꺼짐")
            let after = Set(app.visibleLabels())
            QA.shot(app, "btn-\(row)", self)
            XCTAssertFalse(after.subtracting(before).isEmpty, "'\(row)' 를 눌렀는데 아무 화면도 안 뜸")
            // 돌아오기
            var back = false
            for _ in 0..<3 where !(app.btn("배우는 언어").exists && app.btn("배우는 언어").isHittable) {
                if app.closeTop() { back = true } else { app.swipeDown(velocity: .fast); sleep(1) }
            }
            if !(app.btn("배우는 언어").exists) {
                // 사용 방법 다시 보기 → 온보딩이면 건너뛰기로 끝까지
                let skip = app.buttons.matching(NSPredicate(format: "label IN {'건너뛰기','Skip'}")).firstMatch
                if skip.exists { skip.tap(); sleep(1); back = true }
            }
            XCTAssertTrue(app.btn("배우는 언어").exists || app.gear.exists, "'\(row)' 화면에서 돌아올 길이 없음 (닫기 · 뒤로 · 내려 닫기 모두 안 됨)")
            _ = back
            if !app.btn("배우는 언어").exists && !app.gear.exists { app.relaunch() }
        }
    }

    /// 홈 '+' 메뉴: AI 로 생성 · 직접 만들기 화면이 열리고 취소로 돌아온다.
    func testPlusMenu() {
        let app = QA.app()
        app.launch(); QA.skipOnboarding(app); sleep(2)
        for item in ["AI로 생성하기", "직접 만들기"] {
            app.tapWhenReady(app.buttons.matching(identifier: "plus").allElementsBoundByIndex.last!)
            sleep(1)
            let e = app.any(item)
            XCTAssertTrue(e.waitForExistence(timeout: 4), "+ 메뉴에 '\(item)' 없음")
            e.tap(); sleep(3)
            QA.shot(app, "plus-\(item)", self)
            XCTAssertFalse(app.staticTexts["하루 코스"].isHittable, "'\(item)' 를 눌렀는데 화면이 안 바뀜")
            for _ in 0..<3 where !app.gear.isHittable { if !app.closeTop() { app.swipeDown(velocity: .fast) }; sleep(1) }
            XCTAssertTrue(app.gear.isHittable, "'\(item)' 화면에서 홈으로 못 돌아옴")
        }
    }
}
