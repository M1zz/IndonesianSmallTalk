import XCTest

/// QA 시험이 같이 쓰는 도구. 앱 소스를 보지 않고 화면에서 배운 것만 쓴다.
enum QA {
    static func app(lang: String = "ko", locale: String = "ko_KR", extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(\(lang))", "-AppleLocale", locale] + extra
        return app
    }

    /// 온보딩이 보이면 건너뛴다. 언어와 무관하게 오른쪽 위 첫 버튼 · 마지막 버튼 자리로 찾는다.
    static func skipOnboarding(_ app: XCUIApplication, skipLabel: String = "건너뛰기") {
        let skip = app.buttons[skipLabel]
        if skip.waitForExistence(timeout: 5) { skip.tap(); sleep(1) }
        dismissSheets(app)
    }

    /// 첫 실행에 뜨는 안내 시트 · 알림 권한 등을 닫는다.
    static func dismissSheets(_ app: XCUIApplication) {
        for _ in 0..<3 {
            let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            for l in ["허용", "Allow", "확인", "OK", "허용 안 함", "Don’t Allow"] where springboard.buttons[l].exists {
                springboard.buttons[l].tap()
            }
        }
    }

    static func dump(_ app: XCUIApplication, _ tag: String, _ tc: XCTestCase) {
        let lines = app.debugDescription.split(separator: "\n").filter {
            $0.contains("Button") || $0.contains("TextField") || $0.contains("TextView") || $0.contains("StaticText") || $0.contains("Switch") || $0.contains("Cell") || $0.contains("SearchField") || $0.contains("Alert") || $0.contains("Sheet")
        }.map { line -> String in
            var s = String(line).trimmingCharacters(in: .whitespaces)
            if let r = s.range(of: #", 0x[0-9a-f]+"#, options: .regularExpression) { s.removeSubrange(r) }
            return String(s.prefix(200))
        }
        print("=== DUMP \(tag) ===\n" + lines.joined(separator: "\n") + "\n=== END \(tag) ===")
        shot(app, tag, tc)
    }

    static func shot(_ app: XCUIApplication, _ name: String, _ tc: XCTestCase) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; tc.add(a)
    }
}

extension XCUIApplication {
    /// 어떤 종류든 label 에 글이 든 첫 요소.
    func any(_ text: String) -> XCUIElement {
        descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
    func btn(_ text: String) -> XCUIElement {
        buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
    @discardableResult
    func tapWhenReady(_ e: XCUIElement, timeout: TimeInterval = 8, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard e.waitForExistence(timeout: timeout) else {
            XCTFail("찾지 못함: \(e)", file: file, line: line); return false
        }
        if !e.isHittable { scrollTo(e) }
        e.tap(); return true
    }
    func scrollTo(_ e: XCUIElement, max: Int = 10) {
        for _ in 0..<max where !(e.exists && e.isHittable && e.frame.maxY < frame.maxY - 120 && e.frame.minY > 100) {
            if e.exists && e.frame.minY < 100 { swipeDown() } else { swipeUp() }
        }
    }
    func relaunch() { terminate(); launch(); sleep(3) }
}

extension XCUIApplication {
    /// 아래 탭 막대의 단추들 (언어와 무관하게 자리로 찾는다). 왼쪽부터 대화 · 내 표현 · 키보드 · 퇴근길 모드.
    func tab(_ i: Int) -> XCUIElement {
        let bar = buttons.allElementsBoundByIndex.filter { $0.frame.minY > 815 && $0.frame.minY < 850 && $0.frame.width > 60 && $0.frame.width < 100 }
            .sorted { $0.frame.minX < $1.frame.minX }
        return i < bar.count ? bar[i] : buttons["__없음__"]
    }
    var gear: XCUIElement { buttons["gearshape"] }
    /// 시트 · 밀어넣은 화면을 닫는 단추 (닫기 · 취소 · 뒤로 · Close · Cancel · Back · Done · 완료)
    func closeTop() -> Bool {
        for l in ["닫기", "Close", "취소", "Cancel", "완료", "Done", "BackButton", "뒤로", "Back"] {
            let b = buttons.matching(NSPredicate(format: "label == %@ OR identifier == %@", l, l)).allElementsBoundByIndex.last { $0.isHittable }
            if let b { b.tap(); sleep(1); return true }
        }
        return false
    }
    /// 화면에 보이는 모든 글.
    func visibleLabels() -> [String] {
        descendants(matching: .any).allElementsBoundByIndex.compactMap { e -> String? in
            let l = e.label; return l.isEmpty ? nil : l
        }
    }
}
