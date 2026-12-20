import LeeoKit
import SwiftUI
import UserNotifications

@main
struct IndonesianSmallTalkApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var phraseStore = PhraseStore.shared
    @StateObject private var userReplyStore = UserReplyStore()
    @StateObject private var userScenarioStore = UserScenarioStore()
    @StateObject private var sharedScenarioStore = SharedScenarioStore()
    @StateObject private var sharedReplyStore = SharedReplyStore()
    @StateObject private var aiScenarioStore = AIScenarioStore()
    @StateObject private var slangStore = SlangStore()
    @StateObject private var vocabularyStore = VocabularyStore()
    @StateObject private var journeyProgressStore = JourneyProgressStore()

    init() {
        // LeeoKit 계약을 켜는 한 줄 (→ MalmunSpec). 실행 횟수 · 익명 사용 통계 · 크래시 진단 ·
        // 원격 킬스위치(→ MalmunFlags) · DEBUG 프리플라이트. 모두 FeedbackHub(CloudKit)를 쓴다.
        LeeoKit.bootstrap(MalmunSpec.self, flags: MalmunFlag.self)
        // 오늘의 한마디 알림이 앱을 쓰는 중에도 보이게 (→ ComebackReminder.swift).
        UNUserNotificationCenter.current().delegate = ComebackReminderDelegate.shared
        #if DEBUG
        ScreenshotScene.applyLearningOverride()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                // 개발자가 보낸 의견에 답장하면, 앱이 앞으로 올 때 답장을 시트로 보여 준다 (LeeoKit).
                .leeoFeedbackReplyNotice(MalmunSpec.self)
                // 유료가 되면 콘페티, 모든 사용자는 한 번 감사 인사 (LeeoKit Celebration, LeeoStore 가 판정)
                .leeoCelebrations(appName: Bundle.main.localizedInfoDictionary?["CFBundleDisplayName"] as? String ?? MalmunSpec.appName)
                // 연습을 마친 뒤 즐겁게 쓰는지 한 번 묻는다 (만족 → 리뷰, 아쉬움 → 의견, LeeoKit)
                .leeoSatisfactionCheck(MalmunSpec.self)
                .environmentObject(phraseStore)
                .environmentObject(userReplyStore)
                .environmentObject(userScenarioStore)
                .environmentObject(sharedScenarioStore)
                .environmentObject(sharedReplyStore)
                .environmentObject(aiScenarioStore)
                .environmentObject(slangStore)
                .environmentObject(vocabularyStore)
                .environmentObject(journeyProgressStore)
                // 아이폰 듀오: 창 크기로 접힘을 재서 아래로 흘린다. 시트 · 알림창도 접힌 선을 비킨다 (LeeoKit Fold).
                .foldAware()
                // 숫자는 0-9, 달력은 양력으로 (아랍어에서 ١٢٣ · 이슬람력과 섞이지 않게 → Locale.app)
                .environment(\.locale, .app)
                .task {
                    // 퇴근길 모드가 화면과 같은 저장소를 읽도록
                    DriveContent.phrases = { [phraseStore] in phraseStore.phrases }
                    DriveContent.words = { [vocabularyStore] in vocabularyStore.words }
                    AppDelegate.onShareAccepted = {
                        Task { await refreshAll() }
                    }
                    AppDelegate.onRemoteNotification = {
                        Task { await refreshAll() }
                    }
                    // 산 칸을 영수증으로 다시 읽는다 (팁 · 선물 엔진도 스토어가 함께 깨운다)
                    Task { await MalmunPro.shared.refresh() }
                    await refreshAll()
                    try? await CloudKitService.shared.ensureSubscriptions()
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task { await refreshAll() }
                        // 다른 기기에서 샀거나 구독이 끝났을 수 있다.
                        Task { await MalmunPro.shared.refresh() }
                    }
                    // 내 표현을 Spotlight 에 다시 싣는다 (→ DriveIntents.swift)
                    if phase != .inactive {
                        Task { await PhraseEntity.reindex() }
                    }
                    // 오늘의 한마디 알림을 앞으로 14일 다시 채운다 (배우는 언어가 바뀌었을 수 있다).
                    if phase == .background { ComebackReminder.refresh() }
                    if phase != .inactive { ComebackReminder.refreshWidget() }
                }
        }
    }

    private func refreshAll() async {
        await sharedScenarioStore.refresh()
        await sharedReplyStore.refresh(forScenarios: sharedScenarioStore.allScenarios)
    }
}
