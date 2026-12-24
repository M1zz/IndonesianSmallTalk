import SwiftUI
import LeeoKit

/// 설정 — 말문 Pro · 배우는 언어 · 지원(의견 보내기·리뷰·정책 링크) · 앞으로 만들 기능 · 도움말.
/// 지금 화면에서는 홈 위 막대의 톱니바퀴로 여는 시트, 새 디자인에서는 세 번째 탭(`asTab`)이다.
/// 탭일 때는 배우는 언어가 맨 위에 서고, 키보드 관리와 연습 기록이 한 줄씩 들어온다.
struct SettingsView: View {
    var asTab = false
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var history = PracticeHistoryStore.shared
    @ObservedObject private var pro = MalmunPro.shared
    @State private var showPaywall = false
    @State private var showLanguagePicker = false
    @State private var showOnboarding = false
    @State private var showGraduation = false
    @State private var showManageSubscription = false
    /// 선물이 막혔을 때 여는 문의 화면
    @State private var showGiftSupport = false

    var body: some View {
        NavigationStack {
            List {
                Group {
                    if asTab {
                        Text("설정")
                            .scaledFont(size: 24, weight: .heavy)
                            .foregroundColor(Brand.ink)
                            .accessibilityAddTraits(.isHeader)
                            .listRowSeparator(.hidden)
                        languageBox
                            .listRowSeparator(.hidden)
                    }
                    planSection

                    if asTab {
                        Section {
                            NavigationLink { KeyboardManageView() } label: {
                                Label("키보드 관리", systemImage: "keyboard")
                            }
                            NavigationLink { PracticeHistoryView() } label: {
                                Label {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("연습 기록")
                                        // 아직 기록이 없으면 설명 줄을 두지 않는다
                                        historySubtitle?
                                            .font(.footnote)
                                            .foregroundColor(Brand.sub)
                                    }
                                } icon: {
                                    Image(systemName: "calendar")
                                }
                            }
                        }
                    } else {
                        Section {
                            Button { showLanguagePicker = true } label: {
                                HStack {
                                    Label("배우는 언어", systemImage: "globe")
                                        .foregroundColor(Brand.ink)
                                    Spacer()
                                    Text("\(AppLanguage.learning.flag) \(AppLanguage.learning.localizedName)")
                                        .foregroundColor(Brand.sub)
                                }
                            }
                        } footer: {
                            languageFooter
                        }
                    }

                    // 정한 시간에 오늘의 한마디 — 무료 (→ ComebackReminder.swift)
                    Section {
                        ComebackReminderRows(title: "오늘의 한마디 알림")
                    }

                    Section("지원") {
                        LeeoSupportSection<MalmunSpec>()
                        LeeoShareAppLink<MalmunSpec>()
                        // 앞으로 만들 기능 — 원본은 MalmunRoadmap.swift
                        NavigationLink(LeeoRoadmapText.entry) { RoadmapScreen() }
                    }

                    Section("도움말") {
                        Button { showOnboarding = true } label: {
                            Label("사용 방법 다시 보기", systemImage: "questionmark.circle")
                        }
                    }
                }
                .listRowBackground(asTab ? Brand.sheet : Brand.card)
            }
            .settingsListStyle(flat: asTab)
            .scrollContentBackground(.hidden)
            .background(asTab ? Brand.sheet : Brand.paper)
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(asTab ? .hidden : .automatic, for: .navigationBar)
            .toolbar {
                if !asTab {
                    ToolbarItem(placement: .confirmationAction) {
                        // 다크에서 밝은 쪽빛 바탕에 흰 X 가 묻히지 않게 짙은 쪽빛으로
                        Button("닫기", systemImage: "xmark") { dismiss() }
                            .tint(Brand.nilaFill)
                    }
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showGraduation) {
                LeeoGraduationOfferView(graduate: pro.product(ProEntitlement.graduateID)) {
                    await pro.didChangePurchases()
                }
                .leeoStyle(LeeoStyle(accent: Brand.nilaFill))
            }
            .manageSubscriptionsSheet(isPresented: $showManageSubscription)
            .sheet(isPresented: $showGiftSupport) {
                NavigationStack {
                    LeeoFeedbackView<MalmunSpec>(initialType: .bug, extraInfo: pro.gifts.flatMap(\.supportLines),
                                                 initialCategory: .purchase)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("닫기", systemImage: "xmark") { showGiftSupport = false }
                            }
                        }
                }
                .tint(Brand.nila)
            }
            .sheet(isPresented: $showLanguagePicker) { LanguagePickerSheet() }
            .fullScreenCover(isPresented: $showOnboarding) { OnboardingView().foldConfined() }
        }
        .tint(Brand.nila)
    }

    private var languageFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("앱 화면 언어는 iPhone 설정 ▸ 말문 ▸ 언어에서 바꿀 수 있어요.")
            if VoiceHint.isNeeded {
                Text(VoiceHint.steps)
            }
        }
    }

    /// 탭의 맨 위: 배우는 언어. 설정에서 가장 자주 바꾸는 것이라 테두리 칸 하나로 세운다.
    private var languageBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { showLanguagePicker = true } label: {
                HStack(spacing: 10) {
                    Text(AppLanguage.learning.flag)
                        .font(.system(size: 28))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("배우는 언어")
                            .scaledFont(size: 12)
                            .foregroundColor(Brand.sub)
                        Text(AppLanguage.learning.localizedName)
                            .scaledFont(size: 17, weight: .bold)
                            .foregroundColor(Brand.ink)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text("바꾸기")
                        .scaledFont(size: 13, weight: .bold)
                        .foregroundColor(Brand.nila)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(minHeight: 56)
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Brand.ink, lineWidth: 1.5))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            // 목소리를 받아야 할 때만 안내를 보인다 (앱 화면 언어 안내는 탭에서는 뺐다)
            if VoiceHint.isNeeded {
                Text(VoiceHint.steps)
                    .font(.footnote)
                    .foregroundColor(Brand.sub)
            }
        }
    }

    private var historySubtitle: Text? {
        let stats = history.stats(for: AppLanguage.learning)
        if stats.totalSessions == 0 { return nil }
        if stats.currentStreak > 0 { return Text("\(stats.currentStreak)일 연속 · 이번 주 \(stats.thisWeekCount)회") }
        return Text("이번 주 \(stats.thisWeekCount)회 · 모두 \(stats.totalSessions)회")
    }

    /// 요금제와 응원: 지금 칸 · 페이월(구독 중이면 구독 관리와 '평생으로 바꾸기'), 내 회원 카드, 개발자 응원하기, 선물, 구매 복원.
    @ViewBuilder
    private var planSection: some View {
        Section {
            // 산 사람은 이 자리에서 내 회원 카드로, 무료면 요금제 화면으로 간다
            if let plan = pro.tier.plan {
                LeeoMemberCardRow<MalmunSpec>(plan) { PaywallView() }
            } else {
                Button { showPaywall = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "crown.fill")
                            .foregroundColor(Brand.onOrange)
                            .frame(width: 32, height: 32)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Brand.orange))
                            .accessibilityHidden(true)
                        Text("말문 Plus · Pro", comment: "Paywall title. Malmun is the app name")
                            .foregroundColor(Brand.ink)
                        Spacer()
                        Text(verbatim: pro.tier.title)
                            .foregroundColor(Brand.sub)
                    }
                }
            }
            if pro.subscription != nil {
                Button(LeeoLadderText.manageSubscription) { showManageSubscription = true }
                if pro.product(ProEntitlement.graduateID) != nil {
                    Button(LeeoLadderText.switchToLifetimeEntry) { showGraduation = true }
                }
            }
            // 개발자 응원하기: 팁 상품이 있을 때만 선다
            if let tipJar = pro.tipJar {
                LeeoTipJarLink<MalmunSpec>(tipJar: tipJar)
            }
            // Pro 선물 보내기 · 받은 코드 넣기
            if let gift = pro.gift, let last = pro.gifts.last {
                GiftRows(gift: gift, last: last, gifts: pro.gifts, isPro: pro.tier == .pro,
                         onContactSupport: { showGiftSupport = true })
            }
            if pro.tier < .pro {
                Button {
                    Task { await pro.restore() }
                } label: {
                    HStack {
                        Label("구매 복원", systemImage: "arrow.clockwise")
                        if pro.isWorking {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(pro.isWorking)
            }
        } header: {
            Text(LeeoTipText.planSection)
        } footer: {
            if let error = pro.failureMessage {
                Text(error).foregroundColor(Brand.bad)
            } else if pro.subscription != nil || pro.tier == .free {
                Text("구독 해지·환불은 iPhone 설정 ▸ Apple 계정 ▸ 구독에서 할 수 있어요.")
            }
        }
    }
}

private extension View {
    /// 탭일 때는 카드 없이 줄로 가른 목록, 시트일 때는 기본(묶음 카드) 목록
    @ViewBuilder
    func settingsListStyle(flat: Bool) -> some View {
        if flat { listStyle(.plain) } else { self }
    }
}

// MARK: - 선물

/// 요금제 칸 안, 응원 줄 아래의 **선물** 줄. Pro 를 다른 사람에게 보내고(보내는 사람은 소모성 선물 상품을 산다),
/// 받은 코드는 여기서 넣는다. 받는 사람은 평생 Pro 를 산 것과 같아진다(`MalmunSpec.monetization`).
///
/// ⚠️ 상품이 App Store 에서 와야 줄이 선다(`isAvailable`). 상품을 만들기 전에 이 빌드가 나가도
///    눌러도 안 되는 줄은 보이지 않는다. 단, 이미 결제했거나 주고받은 선물이 있는 사람에게는 늘 보인다 —
///    상품을 못 불러온 날에도 코드를 다시 보거나 문의까지 갈 길이 있어야 한다.
/// ⚠️ 문구는 LeeoKit 카탈로그에 있다(`LeeoGiftText`) — 24개 언어가 이미 들어 있다.
/// ⚠️ 엔진(`LeeoGiftStore`)은 따로 관찰한다. 상품은 앱이 뜬 뒤에 오는데 `MalmunPro` 는 그 변화를 알리지 않는다.
/// 보내는 선물은 평생과 구독(1개월 · 1년)을 한 화면에서 고른다(`LeeoGiftPickerView`).
/// 첫 선물과 마지막 선물을 지켜본다. 상품은 적힌 순서대로 불러오므로 마지막이 오면 다 온 것이다.
private struct GiftRows: View {
    @ObservedObject var gift: LeeoGiftStore
    @ObservedObject var last: LeeoGiftStore
    let gifts: [LeeoGiftStore]
    let isPro: Bool
    /// 선물이 안 되면 결제 번호·코드를 붙여 문의하게 한다. 문의 화면은 설정이 띄운다.
    let onContactSupport: () -> Void

    /// 보낼 수 있는 선물, 싼 것부터: Plus 1개월 · 1년 · 평생, Pro 1개월 · 1년 · 평생. 처음 골라 둔 줄은 맨 끝이다.
    private var senders: [LeeoGiftStore] {
        let terms: [LeeoGiftTerm] = [.month, .year, .lifetime]
        func rank(_ gift: LeeoGiftStore) -> Int {
            (gift.config.tierName == "Plus" ? 0 : 10) + (terms.firstIndex(of: gift.config.term) ?? 0)
        }
        return gifts
            .filter { $0.isAvailable || $0.pendingCount > 0 || !$0.sentGifts.isEmpty }
            .sorted { rank($0) < rank($1) }
    }

    var body: some View {
        let senders = self.senders
        if !senders.isEmpty {
            NavigationLink {
                // 막힌 사람을 놓치지 않게 문의 길을 열어 둔다.
                LeeoGiftPickerView<MalmunSpec>(gifts: senders, showsRedeemLink: false,
                                         onContactSupport: onContactSupport)
            } label: {
                Label(LeeoGiftText.sendEntry, systemImage: "gift.fill")
            }
        }
        // 이미 Pro 인 사람은 받을 것이 없다. 받은 적이 있으면 그 기록을 볼 수 있게만 남긴다.
        if (!senders.isEmpty || gift.redeemed != nil) && (!isPro || gift.redeemed != nil) {
            NavigationLink {
                LeeoGiftRedeemView<MalmunSpec>(gift: gift, onContactSupport: onContactSupport)
            } label: {
                Label(LeeoGiftText.redeemEntry, systemImage: "giftcard")
            }
        }
    }
}
