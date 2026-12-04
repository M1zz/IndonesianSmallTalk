import SwiftUI

struct CoachTipView: View {
    let node: ConversationNode
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    // ── 상단 배너
                    ZStack(alignment: .bottomLeading) {
                        Brand.nilaFill
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("💡")
                                    .font(.system(size: 32))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("코치 팁")
                                        .scaledFont(size: 18, weight: .bold)
                                        .foregroundColor(.white)
                                    if let tip = node.coachTip {
                                        Text(tip.label)
                                            .scaledFont(size: 13)
                                            .foregroundColor(.white.opacity(0.85))
                                    }
                                }
                            }
                            // 해당 대화
                            Text("\"\(node.text)\"")
                                .scaledFont(size: 14, weight: .medium, design: .serif)
                                .italic()
                                .foregroundColor(.white.opacity(0.9))
                                .padding(.top, 2)
                        }
                        .padding(20)
                    }
                    .frame(maxWidth: .infinity, minHeight: 130)

                    VStack(spacing: 16) {
                        // ── 폴라리티 배지
                        if node.polarity != .neutral {
                            HStack {
                                PolarityDetailBadge(polarity: node.polarity)
                                Spacer()
                            }
                        }

                        // ── 뜻 (화면 언어)
                        InfoCard(
                            icon: AppLanguage.native.flag,
                            title: "뜻",
                            content: node.meaning
                        )

                        // ── 발음 가이드
                        if !node.displayRomanization.isEmpty {
                            InfoCard(
                                icon: "🔊",
                                title: "발음 가이드",
                                content: node.displayRomanization,
                                contentStyle: .serif
                            )
                        }

                        // ── 코치 팁
                        if let tip = node.coachTip {
                            TipCard(
                                icon: "💬",
                                title: "스몰토크 전략",
                                content: tip.tip,
                                accentColor: Brand.nila
                            )
                            TipCard(
                                icon: "📌",
                                title: "왜 효과적인가요?",
                                content: tip.why,
                                accentColor: Brand.nila
                            )
                        }

                        // ── 화자 정보
                        InfoCard(
                            icon: node.speaker == .me ? "🧑" : "👤",
                            title: "화자",
                            content: node.speaker.labelKo
                        )
                    }
                    .padding(18)
                }
            }
            .background(Brand.paper)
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

// MARK: - Polarity Detail Badge
struct PolarityDetailBadge: View {
    let polarity: Polarity
    var body: some View {
        HStack(spacing: 6) {
            Text(polarity == .positive ? "😊" : "😟")
                .accessibilityHidden(true)
            (polarity == .positive ? Text("긍정 +") : Text("부정 −"))
                .scaledFont(size: 13, weight: .bold)
                .foregroundColor(Brand.ink)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Brand.chip)
        )
    }
}

// MARK: - Info Card
enum ContentStyle { case normal, serif }

struct InfoCard: View {
    let icon: String
    let title: LocalizedStringKey
    let content: String
    var contentStyle: ContentStyle = .normal

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(icon).scaledFont(size: 14)
                Text(title)
                    .scaledFont(size: 12, weight: .semibold)
                    .foregroundColor(Brand.sub)
            }
            Text(content)
                .font(contentStyle == .serif
                    ? .system(size: 15, design: .serif).italic()
                    : .system(size: 15))
                .foregroundColor(Brand.ink)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Brand.card)
        )
    }
}

// MARK: - Tip Card
struct TipCard: View {
    let icon: String
    let title: LocalizedStringKey
    let content: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(icon).scaledFont(size: 14)
                Text(title)
                    .scaledFont(size: 12, weight: .bold)
                    .foregroundColor(accentColor)
            }
            Text(content)
                .scaledFont(size: 14)
                .foregroundColor(Brand.ink)
                .lineSpacing(3)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Brand.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(accentColor.opacity(0.2), lineWidth: 1)
                )
        )
    }
}
