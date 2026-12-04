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
    /// 설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기. 꺼져 있으면 지금 화면(옛 홈 · + 단추가 있는 탭 막대)이다.
    @AppStorage(LeeoPreview.key("design.new")) private var newDesign = false
    // 지금 화면의 + 메뉴 (새 디자인에서는 홈의 '내가 만든 장면' 이 맡는다)
    @EnvironmentObject var aiScenarioStore: AIScenarioStore
    @State private var showAddMenu = false
    @State private var showAddScenario = false
    @State private var showGenerateScenario = false
    /// 중국 본토 계정이면 AI 생성 메뉴를 감춘다(`ChinaMainlandGate`). 확인 전에는 안 보인다.
    @State private var aiAllowed = false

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
        .task { aiAllowed = await ChinaMainlandGate.allowsAIGeneration() }
        .sheet(isPresented: $showAddScenario) {
            AddScenarioView()
        }
        .sheet(isPresented: $showGenerateScenario) {
            GenerateScenarioView()
                .environmentObject(aiScenarioStore)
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
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                NavigationStack {
                    if newDesign { HomeView() } else { LegacyHomeView() }
                }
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
            .safeAreaInset(edge: .bottom) {
                if newDesign { floatingBar } else { legacyFloatingBar }
            }
            .id(learningRaw)
            // Spotlight · Siri 에서 고른 내 표현 → '내 표현' 탭 (여는 건 MyPhrasesView)
            .onChange(of: PhraseOpenRequest.shared.phraseID, initial: true) { _, id in
                if id != nil { selectedTab = 1 }
            }

            if !newDesign, showAddMenu {
                Color.black.opacity(0.28)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                            showAddMenu = false
                        }
                    }
                    .transition(.opacity)

                legacyAddMenuSheet
                    .transition(.motion(.move(edge: .bottom).combined(with: .opacity)))
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.82), value: showAddMenu)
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

    // MARK: - 지금 화면 (새 디자인을 켜지 않았을 때)
    // 새 디자인을 모두에게 내는 배포에서 이 묶음과 위의 + 메뉴 상태 · 시트, LegacyHomeView.swift 를 지운다.

    private var legacyFloatingBar: some View {
        HStack {
            HStack(spacing: 0) {
                legacyTabButton(tag: 0, icon: "bubble.left.and.bubble.right", label: "대화")
                legacyTabButton(tag: 1, icon: "text.book.closed", label: "내 표현")
                legacyTabButton(tag: 2, icon: "keyboard", label: "키보드")
                legacyTabButton(tag: 3, icon: "car", label: "퇴근길 모드")
            }
            .padding(6)
            .glassOrMaterial(in: Capsule())

            Spacer()

            Button {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                    showAddMenu.toggle()
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Brand.onOrange)
                    .rotationEffect(.degrees(showAddMenu ? 45 : 0))
                    .frame(width: 52, height: 52)
                    .background(Brand.orange, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(showAddMenu ? Text("닫기") : Text("추가하기"))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var legacyAddMenuSheet: some View {
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                if aiAllowed {
                legacyAddMenuRow(
                    icon: "sparkles",
                    title: "AI로 생성하기",
                    subtitle: "주제를 입력하면 AI가 대화를 만들어줘요",
                    color: Brand.nila
                ) {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) { showAddMenu = false }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        // AI 시나리오 만들기는 Pro (이미 만든 AI 시나리오는 그대로 보고 연습한다)
                        if pro.allows(.aiScenario) { showGenerateScenario = true } else { pro.showPaywall(.aiScenario) }
                    }
                }

                Divider()
                    .padding(.leading, 74)
                }

                legacyAddMenuRow(
                    icon: "square.and.pencil",
                    title: "직접 만들기",
                    subtitle: "대화 노드를 직접 입력해요",
                    color: Brand.orangeText
                ) {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) { showAddMenu = false }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { showAddScenario = true }
                }
            }
            .glassOrMaterial(in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) { showAddMenu = false }
            } label: {
                Text("취소")
                    .scaledFont(size: 17, weight: .semibold)
                    .foregroundColor(Brand.ink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .glassOrMaterial(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 96)
    }

    private func legacyAddMenuRow(
        icon: String, title: LocalizedStringKey, subtitle: LocalizedStringKey,
        color: Color, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(color.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(color)
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .scaledFont(size: 15, weight: .semibold)
                        .foregroundColor(Brand.ink)
                    Text(subtitle)
                        .scaledFont(size: 12)
                        .foregroundColor(Brand.sub)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .scaledFont(size: 12, weight: .medium)
                    .foregroundColor(Brand.sub)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func legacyTabButton(tag: Int, icon: String, label: LocalizedStringKey) -> some View {
        Button { selectedTab = tag } label: {
            Image(systemName: icon)
                .font(.system(size: 17, weight: selectedTab == tag ? .semibold : .regular))
                .symbolVariant(selectedTab == tag ? .fill : .none)
                .foregroundColor(selectedTab == tag ? Brand.nila : Brand.sub)
                .frame(width: 52, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .accessibilityAddTraits(selectedTab == tag ? .isSelected : [])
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
