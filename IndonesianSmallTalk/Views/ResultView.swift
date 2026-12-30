import SwiftUI
import LeeoKit

struct ResultView: View {
    @ObservedObject var session: PracticeSession
    /// 연습 기록에 남길 방식 (텍스트/음성)
    var mode: PracticeRecord.Mode = .text
    /// 연습 화면 안에서 결과를 보여 줄 때(음성 연습). 다시 연습해도 화면을 닫지 않는다.
    var staysOnRestart = false
    let onRestart: () -> Void
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var pro = MalmunPro.shared
    /// 방금 끝낸 연습이 기록되면 팁 순간을 다시 본다.
    @ObservedObject private var history = PracticeHistoryStore.shared
    @State private var showTree = false
    @State private var animateScore = false

    private var positiveRatio: Double {
        guard session.totalChoices > 0 else { return 0 }
        return Double(session.positiveChoices) / Double(session.totalChoices)
    }

    private var gradeEmoji: String {
        if positiveRatio >= 0.8 { return "🏆" }
        if positiveRatio >= 0.6 { return "⭐" }
        if positiveRatio >= 0.4 { return "👍" }
        return "💪"
    }

    private var gradeLabel: String {
        if positiveRatio >= 0.8 { return String(localized: "훌륭해요!") }
        if positiveRatio >= 0.6 { return String(localized: "잘했어요!") }
        if positiveRatio >= 0.4 { return String(localized: "괜찮아요") }
        return String(localized: "연습이 더 필요해요")
    }

    var body: some View {
        content
            .onAppear {
                // 연습 한 번에 한 번만 기록. 표시는 세션에 둔다 — 화면이 다시 만들어져도 또 기록하지 않게
                guard !session.recorded else { return }
                session.recorded = true
                PracticeHistoryStore.shared.record(
                    scenario: session.scenario, mode: mode,
                    score: Int((positiveRatio * 100).rounded()),
                    lines: session.currentPath.count
                )
                pro.notePracticeFinished()
            }
            // 결과를 보고 나갈 때, 다섯 번째 대화를 마친 무료 칸 사람에게 평생 한 번 Plus 를 보인다.
            .onDisappear { pro.offerAfterPracticeIfDue() }
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 20) {
                // ── 결과 헤더
                cut(resultHeader, 0)

                // ── 통계 카드
                cut(statsGrid, 1)

                // ── 개발자 응원 부탁 — 이미 Pro 인 사람에게만, 드물게(LeeoTipAskPolicy)
                if pro.tier == .pro, let tipJar = pro.tipJar {
                    LeeoTipAskSlot<MalmunSpec>(tipJar: tipJar, reached: MalmunTipMoments.reachedNow)
                }

                // ── 대화 복습
                cut(conversationReview, 2)

                // ── 버튼들
                cut(actionButtons, 3)
            }
            .padding(18)
            .padding(.bottom, 90)
        }
        .background(Brand.paper)
        .navigationBarHidden(true)
        .sheet(isPresented: $showTree) {
            TreeSheetView(scenario: session.scenario)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.2)) {
                animateScore = true
            }
        }
    }

    /// 컷의 호흡: 등급 → 숫자 → 복습 → 단추 순서로 드러난다. 음성 연습 화면 안에서 보일 때는 그대로 둔다.
    @ViewBuilder
    private func cut(_ view: some View, _ order: Int) -> some View {
        if staysOnRestart { view } else { view.leeoStagger(order) }
    }

    // MARK: Header
    private var resultHeader: some View {
        VStack(spacing: 12) {
            Text(gradeEmoji)
                .font(.system(size: 60))
                .scaleEffect(animateScore ? 1 : 0.3)
                .animation(.spring(response: 0.5, dampingFraction: 0.5).delay(0.1), value: animateScore)

            Text(gradeLabel)
                .scaledFont(size: 26, weight: .bold, design: .rounded)
                .foregroundColor(Brand.ink)

            Text(session.feedbackMessage)
                .scaledFont(size: 17)
                .foregroundColor(Brand.sub)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 10)
    }

    // MARK: Stats Grid
    private var statsGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
            StatCard(icon: "⭐", value: "\(session.score)", label: "점수", color: Brand.orangeText)
            StatCard(icon: "💬", value: "\(session.totalChoices)", label: "대화 턴", color: Brand.nila)
            StatCard(icon: "😊", value: "\(session.positiveChoices)", label: "긍정 선택", color: Brand.good)
        }
    }

    // MARK: Conversation Review
    private var conversationReview: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("🔁 대화 복습")
                    .scaledFont(size: 17, weight: .bold)
                Spacer()
            }

            ForEach(Array(session.currentPath.enumerated()), id: \.element.id) { idx, node in
                ReviewRow(node: node, index: idx)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Brand.card)
        )
    }

    // MARK: Buttons
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button(action: {
                showTree = true
            }) {
                Label("대화 트리 보기", systemImage: "tree")
                    .scaledFont(size: 17, weight: .semibold)
                    .foregroundColor(Brand.nila)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Brand.nila.opacity(0.1))
                            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Brand.nila.opacity(0.3)))
                    )
            }

            Button(action: {
                onRestart()
                if !staysOnRestart { dismiss() }
            }) {
                Label("다시 연습하기", systemImage: "arrow.clockwise")
                    .scaledFont(size: 17, weight: .semibold)
                    .foregroundColor(Brand.onOrange)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Brand.orange, in: RoundedRectangle(cornerRadius: 14))
            }

            Button(action: { dismiss() }) {
                Text("홈으로 돌아가기")
                    .scaledFont(size: 17)
                    .foregroundColor(Brand.sub)
            }
        }
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let icon: String
    let value: String
    let label: LocalizedStringKey
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Text(icon).scaledFont(size: 24)
            Text(value)
                .scaledFont(size: 22, weight: .bold, design: .rounded)
                .foregroundColor(color)
            Text(label)
                .scaledFont(size: 17)
                .foregroundColor(Brand.sub)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Brand.card)
        )
    }
}

// MARK: - Review Row
struct ReviewRow: View {
    let node: ConversationNode
    let index: Int
    @State private var showTranslation = false

    var isMe: Bool { node.speaker == .me }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(isMe ? "🧑" : "👤")
                .scaledFont(size: 17)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(node.speaker.labelKo)
                        .scaledFont(size: 17, weight: .bold)
                        .foregroundColor(isMe ? Brand.orangeText : Brand.nila)
                    if node.polarity != .neutral {
                        Text(node.polarity == .positive ? "+" : "−")
                            .scaledFont(size: 17, weight: .black)
                            .foregroundColor(Brand.sub)
                    }
                }
                Text(node.text.bidiIsolated)
                    .scaledFont(size: 17)
                    .foregroundColor(Brand.ink)
                if showTranslation {
                    Text(node.meaning.bidiIsolated)
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                        .transition(.opacity)
                }
            }
            Spacer()
            Image(systemName: showTranslation ? "eye.slash" : "eye")
                .scaledFont(size: 11)
                .foregroundColor(Brand.sub)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(index % 2 == 0 ? Brand.chip : Color.clear)
        )
        // 대화 화면 말풍선처럼 줄 어디를 눌러도 뜻이 펼쳐진다
        .contentShape(Rectangle())
        .onTapGesture(perform: toggle)
        .accessibilityElement(children: .combine)
        .accessibleTap(hint: showTranslation ? "뜻 숨기기" : "탭하면 뜻 보기", toggle)
    }

    private func toggle() {
        withAnimation { showTranslation.toggle() }
    }
}

// MARK: - Tree Sheet
struct TreeSheetView: View {
    let scenario: ConversationScenario
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TreeMapView(scenario: scenario)
                .navigationTitle(Text("대화 트리 · \(scenario.titleKo.bidiIsolated)"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("닫기", systemImage: "xmark") { dismiss() }
                            .fontWeight(.semibold)
                    }
                }
        }
    }
}
