#if DEBUG
import LeeoKit
import SwiftUI

/// 앱스토어 스크린샷 전용 장면 (Debug 빌드에만 있다). 시뮬레이터에서 손으로 누르지 않고
/// 같은 화면을 언어마다 똑같이 찍으려고 실행 인자로 연다.
///   -ScreenshotScene home | practice | drive | script | pronunciation | paywall | journey | timetable | settings | vocabulary | myscenes | voice
///                    | scene | mine | pick   (새 디자인의 장면 · 내 표현 ▸ 내가 만든 장면 · 다른 장면 고르기)
///   -ScreenshotLearning <AppLanguage.rawValue>   (배울 언어를 못 박는다)
/// 찍는 스크립트: scripts/capture_store_screenshots.sh
enum ScreenshotScene: String {
    case home, practice, drive, script, pronunciation, paywall, journey, timetable, settings, vocabulary, myscenes, voice
    case scene, mine, pick

    static var current: ScreenshotScene? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-ScreenshotScene"), i + 1 < args.count else { return nil }
        return ScreenshotScene(rawValue: args[i + 1])
    }

    static var isActive: Bool { current != nil }

    /// 새 디자인(`-leeo.preview.design.new YES`)에서는 이 장면들이 덮개가 아니라 제자리(탭 · 홈 안)에서 열린다.
    static var opensInPlace: Bool {
        guard UserDefaults.standard.bool(forKey: LeeoPreview.key("design.new")), let current else { return false }
        return [.settings, .mine, .scene, .pick].contains(current)
    }

    /// 새 디자인에서 처음 보일 탭
    static var startTab: Int {
        guard opensInPlace else { return 0 }
        switch current {
        case .mine: return 1
        case .settings: return 2
        default: return 0
        }
    }

    /// 앱이 뜨기 전에 (IndonesianSmallTalkApp.init) 배울 언어를 맞춘다.
    static func applyLearningOverride() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-ScreenshotLearning"), i + 1 < args.count,
              let lang = AppLanguage(rawValue: args[i + 1]) else { return }
        LanguagePrefs.defaults.set(lang.rawValue, forKey: LanguagePrefs.learningKey)
        UserDefaults.standard.set(true, forKey: DriveSettings.guideSeenKey)
    }

    /// 그 언어에서 보여 줄 대표 대화 (인도네시아어는 공들인 스몰토크, 나머지는 식당 주문)
    static var showcaseScenario: ConversationScenario? {
        let lang = AppLanguage.learning
        if let talk = ScenarioLibrary.smallTalk(for: lang).first(where: { $0.title == "Kafe" || $0.emoji == "☕" })
            ?? ScenarioLibrary.smallTalk(for: lang).first {
            return talk
        }
        let situations = ScenarioLibrary.situations(for: lang)
        return situations.first { $0.key.hasSuffix("-ordering") } ?? situations.first
    }

    /// 대화를 두 걸음 진행해 둔 연습 세션 (빈 화면 대신 주고받는 모습)
    static func showcaseSession() -> PracticeSession? {
        guard let s = showcaseScenario else { return nil }
        let session = PracticeSession(scenario: s)
        for _ in 0..<2 {
            guard let next = session.availableChoices.first(where: { $0.polarity == .positive })
                    ?? session.availableChoices.first else { break }
            session.choose(next)
        }
        return session
    }
}

/// 장면을 띄우는 껍데기 (ContentView 위에 전체 화면으로)
struct ScreenshotSceneHost: View {
    let scene: ScreenshotScene

    var body: some View {
        // 페이월은 스스로 NavigationStack 을 가진다
        if scene == .paywall {
            PaywallView(feature: .situations)
        } else if scene == .settings {
            SettingsView()
        } else {
            scenes
        }
    }

    private var scenes: some View {
        NavigationStack {
            switch scene {
            case .practice:
                if let session = ScreenshotScene.showcaseSession() { PracticeView(session: session) }
            case .script:
                if let s = ScreenshotScene.showcaseScenario { ScriptView(scenario: s) }
            case .pronunciation:
                if let s = ScreenshotScene.showcaseScenario { PronunciationPracticeView(scenario: s) }
            case .drive:
                DriveModeView()
                    .onAppear { DriveSession.shared.debugShowcase() }
            case .journey:
                if let course = ScenarioLibrary.courses(for: AppLanguage.learning).first { JourneyDetailView(course: course) }
            case .timetable:
                JourneyTimetableView()
            case .vocabulary:
                MyPhrasesView()
            case .myscenes, .mine:
                MyScenesView()
            case .scene:
                if let stop = ScenarioLibrary.courses(for: AppLanguage.learning).first?.stops.first {
                    SceneView(scenario: stop.scenario, stop: stop, number: 1)
                } else if let s = ScreenshotScene.showcaseScenario {
                    SceneView(scenario: s)
                }
            case .pick:
                ScenePickerView()
            case .voice:
                if let session = ScreenshotScene.showcaseSession() { VoicePracticeView(session: session) }
            case .home, .paywall, .settings:
                EmptyView()
            }
        }
    }
}
#endif
