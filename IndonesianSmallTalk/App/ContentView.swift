import LeeoKit
import SwiftUI

struct ContentView: View {
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    /// 배우는 언어가 바뀌면 화면 전체를 새로 그린다 (모든 목록이 언어별이라서).
    @AppStorage(LanguagePrefs.learningKey, store: LanguagePrefs.defaults) private var learningRaw = ""
    @State private var selectedTab = 0
    @State private var showOnboarding = false
    @ObservedObject private var pro = MalmunPro.shared
    @State private var showGraduation = false

    var body: some View {
        // 아이폰 듀오를 펴면 고르는 쪽(가로면 왼쪽, 세로면 아래)에 지금 화면, 결과 쪽(오른쪽, 위)에 연습 기록.
        // 접혀 있거나 보통 아이폰이면 고르는 쪽만 그린다. 지금 화면 그대로다.
        // 떠 있는 탭 막대도 고르는 쪽 판 안에 있어 접힌 선을 넘지 않는다.
        FoldSplitView {
            tabs
        } result: {
            NavigationStack { PracticeHistoryView() }
                .id(learningRaw)
                // 이 판 안에서는 접히지 않은 화면처럼 선다.
                .environment(\.foldLayout, .single)
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            OnboardingView()
                .foldConfined()
        }
        // 잠긴 기능을 누르면 그 칸을 앞세운 페이월 (사면 저절로 닫힌다)
        .sheet(item: $pro.paywallFeature) { feature in
            PaywallView(feature: feature)
        }
        .sheet(isPresented: $pro.showGeneralPaywall) {
            PaywallView()
        }
        // App Store 이벤트 링크(<번들 ID>://paywall)로 열리면 요금제를 띄운다 (LeeoKit).
        .leeoPaywallLink(isPresented: $pro.showGeneralPaywall)
        // 구독 졸업: 6개월째와 갱신 7일 전에 한 번씩 (산 뒤 구독 관리 화면으로 해지를 돕는다)
        .sheet(isPresented: $showGraduation) {
            LeeoGraduationOfferView(graduate: pro.product(ProEntitlement.graduateID)) {
                await pro.didChangePurchases()
            }
            .leeoStyle(LeeoStyle(accent: Brand.nilaFill))
        }
        .onChange(of: pro.graduationIsDue) { _, due in
            guard due, !showOnboarding else { return }
            pro.markGraduationOffered()
            showGraduation = true
        }
        #if DEBUG
        .fullScreenCover(isPresented: .constant(ScreenshotScene.current.map { $0 != .home } ?? false)) {
            if let scene = ScreenshotScene.current { ScreenshotSceneHost(scene: scene) }
        }
        #endif
        .task {
            if !hasSeenOnboarding {
                showOnboarding = true
            } else if !LanguagePrefs.hasChosenLearning {
                // 다국어 이전부터 쓰던 사용자: 하던 언어(인도네시아어)를 그대로 고른 것으로 둔다.
                learningRaw = AppLanguage.learning.rawValue
            }
        }
    }

    // MARK: Tabs

    private var tabs: some View {
        TabView(selection: $selectedTab) {
            NavigationStack { HomeView() }
                .toolbar(.hidden, for: .tabBar)
                .tag(0)
            NavigationStack { MyPhrasesView() }
                .toolbar(.hidden, for: .tabBar)
                .tag(1)
            NavigationStack { KeyboardManageView() }
                .toolbar(.hidden, for: .tabBar)
                .tag(2)
            NavigationStack { DriveModeView() }
                .toolbar(.hidden, for: .tabBar)
                .tag(3)
        }
        .safeAreaInset(edge: .bottom) { floatingBar }
        .id(learningRaw)
        // Spotlight · Siri 에서 고른 내 표현 → '내 표현' 탭 (여는 건 MyPhrasesView)
        .onChange(of: PhraseOpenRequest.shared.phraseID, initial: true) { _, id in
            if id != nil { selectedTab = 1 }
        }
    }

    // MARK: Floating Bar

    /// 탭 넷. 그림만으로는 뜻을 알기 어려워 이름을 함께 적는다.
    /// (새 장면 만들기는 홈의 '내가 만든 장면' 으로 옮겼다)
    private var floatingBar: some View {
        HStack(spacing: 0) {
            tabButton(tag: 0, icon: "bubble.left.and.bubble.right", label: "대화")
            tabButton(tag: 1, icon: "text.book.closed", label: "내 표현")
            tabButton(tag: 2, icon: "keyboard", label: "키보드")
            tabButton(tag: 3, icon: "car", label: "퇴근길 모드")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .glassOrMaterial(in: Capsule())
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
    }

    // MARK: Tab Button

    private func tabButton(tag: Int, icon: String, label: LocalizedStringKey) -> some View {
        let selected = selectedTab == tag
        return Button { selectedTab = tag } label: {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: selected ? .semibold : .regular))
                    .symbolVariant(selected ? .fill : .none)
                    .frame(height: 22)
                // 탭 이름은 시스템 탭 막대처럼 크기를 고정하고, 큰 글씨 사용자는 길게 눌러 크게 본다
                Text(label)
                    .font(.system(size: 11, weight: selected ? .bold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundColor(selected ? Brand.nila : Brand.sub)
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityShowsLargeContentViewer {
            Label(label, systemImage: icon)
        }
    }
}

// MARK: - Glass / Material helper

private extension View {
    @ViewBuilder
    func glassOrMaterial<S: Shape>(in shape: S) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(in: shape)
        } else {
            self
                .background(.regularMaterial, in: shape)
                .shadow(color: .black.opacity(0.10), radius: 16, x: 0, y: 4)
        }
    }
}
