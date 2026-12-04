//
//  새 디자인을 모두에게 내는 배포에서 이 파일을 지운다.
//
//  디자인을 바꾸기 전의 회화 연습 말풍선과 고르는 칸.
//  설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기(`design.new`)를 켜지 않았을 때 보인다.
//  짜임만 옛 것이고 색은 새 colorset(Brand)을 쓴다.
//

import SwiftUI

// MARK: - Chat Bubble View
struct LegacyChatBubbleView: View {
    let node: ConversationNode
    let isLatest: Bool
    let showTranslation: Bool
    var isSpeakingThis: Bool = false
    let onToggleTranslation: () -> Void
    var onSpeak: (() -> Void)? = nil

    private var isMe: Bool { node.speaker == .me }

    private var bubbleColor: Color {
        if isMe {
            return Brand.mine
        } else {
            return Brand.card
        }
    }

    private var borderColor: Color {
        if isLatest {
            return isMe ? Brand.orange.opacity(0.5) : Brand.nila.opacity(0.5)
        }
        return Brand.sub.opacity(0.5)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if isMe { Spacer(minLength: 40) }

            VStack(alignment: isMe ? .trailing : .leading, spacing: 4) {
                // 스피커 + 폴라리티 + 재생
                HStack(spacing: 6) {
                    if !isMe { speakerLabel }
                    if node.polarity != .neutral { polarityBadge }
                    if isMe { speakerLabel }
                    if let onSpeak {
                        Button(action: onSpeak) {
                            Image(systemName: isSpeakingThis ? "speaker.wave.2.fill" : "play.circle.fill")
                                .scaledFont(size: 14)
                                .foregroundColor(isSpeakingThis ? Brand.nila : Brand.sub)
                                .symbolEffect(.bounce, value: isSpeakingThis)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("듣기"))
                    }
                }

                // 말풍선
                VStack(alignment: .leading, spacing: 6) {
                    // 배우는 언어 (메인)
                    Text(node.text.bidiIsolated)
                        .scaledFont(size: 15, weight: isLatest ? .semibold : .regular)
                        .foregroundColor(Brand.ink)
                        .multilineTextAlignment(.leading)

                    // 발음
                    if !node.displayRomanization.isEmpty {
                        Text(node.displayRomanization.bidiIsolated)
                            .scaledFont(size: 11, design: .serif)
                            .italic()
                            .foregroundColor(Brand.sub)
                    }

                    // 번역 (탭 토글)
                    if showTranslation {
                        Divider()
                        Text(node.meaning.bidiIsolated)
                            .scaledFont(size: 12)
                            .foregroundColor(Brand.sub)
                            .transition(.motion(.opacity.combined(with: .move(edge: .top))))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(bubbleColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(borderColor, lineWidth: isLatest ? 1.5 : 0.5)
                        )
                )
                .onTapGesture {
                    withAnimation(.spring(response: 0.3)) {
                        onToggleTranslation()
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibleTap(hint: showTranslation ? "뜻 숨기기" : "탭하면 뜻 보기") {
                    withAnimation(.spring(response: 0.3)) { onToggleTranslation() }
                }

                Text("탭하면 뜻 보기")
                    .scaledFont(size: 9)
                    .foregroundColor(Brand.sub)
                    .accessibilityHidden(true)
            }

            if !isMe { Spacer(minLength: 40) }
        }
        .padding(.vertical, 5)
    }

    private var speakerLabel: some View {
        Text(node.speaker.labelKo)
            .scaledFont(size: 9.5, weight: .semibold)
            .foregroundColor(isMe ? Brand.orangeText : Brand.nila)
    }

    private var polarityBadge: some View {
        (node.polarity == .positive ? Text("긍정 +") : Text("부정 −"))
            .scaledFont(size: 9, weight: .bold)
            .foregroundColor(node.polarity == .positive
? Brand.good : Brand.bad)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(node.polarity == .positive ? Brand.good.opacity(0.12) : Brand.bad.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(
                                node.polarity == .positive ? Brand.good.opacity(0.4) : Brand.bad.opacity(0.3),
                                lineWidth: 0.8
                            )
                    )
            )
    }
}

// MARK: - Choice Button
struct LegacyChoiceButton: View {
    let node: ConversationNode
    let index: Int
    let onTap: () -> Void
    let onTipTap: () -> Void
    @State private var pressed = false

    private var accentColor: Color {
        node.polarity == .positive ? Brand.good : node.polarity == .negative ? Brand.orangeText : Brand.nila
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                // 번호 배지
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.15))
                        .frame(width: 28, height: 28)
                    Text("\(index + 1)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(node.text.bidiIsolated)
                            .scaledFont(size: 14, weight: .medium)
                            .foregroundColor(Brand.ink)
                            .multilineTextAlignment(.leading)
                        if node.isUserAdded {
                            Text("내가 추가")
                                .scaledFont(size: 9, weight: .bold)
                                .foregroundColor(Brand.orangeText)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Brand.mine)
                                )
                        }
                    }
                    if !node.displayRomanization.isEmpty {
                        Text(node.displayRomanization.bidiIsolated)
                            .scaledFont(size: 10.5, design: .serif)
                            .italic()
                            .foregroundColor(Brand.sub)
                    }
                    Text(node.meaning.bidiIsolated)
                        .scaledFont(size: 11)
                        .foregroundColor(Brand.sub)
                }

                Spacer()

                // 폴라리티 + 팁 버튼 (세로 스택)
                VStack(spacing: 6) {
                    if node.polarity != .neutral {
                        Text(node.polarity == .positive ? "+" : "−")
                            .font(.system(size: 13, weight: .black))
                            .foregroundColor(node.polarity == .positive ? Brand.good : Brand.orangeText)
                            .frame(width: 22, height: 22)
                            .background(
                                Circle()
                                    .fill(node.polarity == .positive ? Brand.good.opacity(0.12) : Brand.orangeText.opacity(0.12))
                            )
                            .accessibilityLabel(node.polarity == .positive ? Text("긍정") : Text("부정"))
                    }
                    if node.coachTip != nil {
                        Button(action: onTipTap) {
                            Image(systemName: "lightbulb.fill")
                                .font(.system(size: 11))
                                .foregroundColor(Brand.orangeText)
                                .frame(width: 22, height: 22)
                                .background(Circle().fill(Brand.mine))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("코치 팁"))
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Brand.card)
                    .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(accentColor.opacity(0.25), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PressableButtonStyle())
        // 버튼 안의 팁 버튼은 VoiceOver 가 따로 못 누르니 동작으로 연다
        .accessibilityActions {
            if node.coachTip != nil {
                Button("코치 팁", action: onTipTap)
            }
        }
    }
}
