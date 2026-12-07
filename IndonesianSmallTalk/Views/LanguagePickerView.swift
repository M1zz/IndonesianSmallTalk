import SwiftUI

// MARK: - Brand

/// 말문 브랜드 색. 아이콘(scripts/make_app_icon.py)과 같은 파랑 → 남색 바탕, 돌아오는 말풍선은 주황.
/// 말문의 색 규칙: **쪽빛은 듣는 말, 주황은 내 말.**
/// 아이콘의 두 말풍선 그대로다. 쪽빛(nila)은 상대의 말 · 코스 · 앱의 틀, 주황(orange)은 내 말풍선 ·
/// 내 차례의 답 · 주요 단추. 화면에 주황이 보이면 "지금 내가 말할 차례"다.
/// 값은 Assets 의 colorset 에 있다 (기본 / 고대비 / 다크 / 다크 고대비, 글자 대비 4.5:1 · 고대비 7:1 이상).
enum Brand {
    /// 쪽빛 글자 · 아이콘 · 상대의 말 표시 (다크에서는 밝아진다)
    static let nila = Color("Nila")
    /// 쪽빛 바탕. 흰 글자가 올라간다 (화면 모드와 상관없이 짙다)
    static let nilaFill = Color("NilaFill")
    /// 말문 주황 바탕: 주요 단추 · 내 차례. 위에는 흰 글자가 아니라 `onOrange` 를 쓴다
    static let orange = Color("MalmunOrange")
    static let onOrange = Color("OnOrange")
    /// 주황 글자: "나", 내 차례 물음, 별 점수
    static let orangeText = Color("OrangeText")
    /// 내 말풍선 · 고른 칸의 옅은 주황 바탕
    static let mine = Color("MineBubble")

    static let paper = Color("Paper")
    /// 새 화면의 바탕: 밝을 때는 흰색, 어두울 때는 Paper. 카드 없이 이 위에 글자와 가는 줄만 둔다
    static let sheet = Color("Sheet")
    static let card = Color("Card")
    static let chip = Color("Chip")
    /// 카드 · 탭 막대의 가는 테두리. 카드와 바탕이 거의 같은 밝기라 테두리로 가른다.
    static let line = Color("Line")
    static let ink = Color("Ink")
    static let sub = Color("Sub")

    /// 판정 색. 색만으로 가르지 않게 아이콘 · 글과 함께 쓴다
    static let good = Color("Good")
    static let bad = Color("Bad")
    /// 흰 아이콘이 올라가는 녹음 · 멈춤 단추 바탕
    static let badFill = Color("BadFill")

    /// 늘 어두운 화면(퇴근길 · 음성 연습) 바탕에 쓰는 짙은 쪽빛
    static let deep = Color(red: 0.12, green: 0.16, blue: 0.47)

    static var gradient: LinearGradient {
        LinearGradient(colors: [nilaFill, deep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// 주요 단추: 주황 바탕에 짙은 글자. 한 화면에 하나만 둔다.
struct MalmunPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaledFont(size: 16, weight: .bold)
            .foregroundColor(isEnabled ? Brand.onOrange : Brand.sub)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(isEnabled ? Brand.orange : Brand.chip))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// 가는 줄 하나로 가르는 한 줄. 카드 없이 `Brand.sheet` 바탕 위에 선다. 줄 전체가 한 단추의 이름표다.
struct LineRow<Trailing: View>: View {
    let title: Text
    var subtitle: Text? = nil
    @ViewBuilder var trailing: Trailing

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Brand.line).frame(height: 1)
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    title
                        .scaledFont(size: 15, weight: .bold)
                        .foregroundColor(Brand.ink)
                    subtitle?
                        .scaledFont(size: 12)
                        .foregroundColor(Brand.sub)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                trailing
            }
            .padding(.vertical, 10)
            .frame(minHeight: 54)
        }
        .contentShape(Rectangle())
    }
}

extension LineRow where Trailing == LineRowChevron {
    init(title: Text, subtitle: Text? = nil) {
        self.init(title: title, subtitle: subtitle) { LineRowChevron() }
    }
}

struct LineRowChevron: View {
    var body: some View {
        Image(systemName: "chevron.forward")
            .scaledFont(size: 11, weight: .semibold)
            .foregroundColor(Brand.sub)
            .accessibilityHidden(true)
    }
}

// MARK: - Dynamic Type

extension View {
    /// 디자인에서 정한 글자 크기를 '더 큰 텍스트' 설정만큼 키운다.
    /// 기본 크기에서는 그대로이고, 크기가 가까운 글꼴 스타일과 같은 비율로 커진다.
    func scaledFont(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> some View {
        modifier(ScaledFont(size: size, weight: weight, design: design))
    }
}

private struct ScaledFont: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let size: CGFloat
    let weight: Font.Weight
    let design: Font.Design

    func body(content: Content) -> some View {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let scaled = UIFontMetrics(forTextStyle: textStyle).scaledValue(for: Self.readable(size), compatibleWith: traits)
        content.font(.system(size: scaled, weight: weight, design: design))
    }

    /// 작은 글자를 읽을 만한 크기로 올린다. 화면마다 적은 크기(대부분 11~14)가 iOS 본문(17)보다 한참 작아
    /// 앱 전체가 안 보였다. 작을수록 많이(최대 3pt) 올리고 20pt 부터는 그대로 — 크기 순서는 바뀌지 않는다.
    /// 9 → 12, 12 → 15, 14 → 17, 16 → 18, 18 → 19
    static func readable(_ size: CGFloat) -> CGFloat {
        size + min(3, max(0, (20 - size) / 2))
    }

    /// 기본 크기가 가장 가까운 글꼴 스타일
    private var textStyle: UIFont.TextStyle {
        switch size {
        case ..<11.5: .caption2
        case ..<12.5: .caption1
        case ..<14: .footnote
        case ..<15.5: .subheadline
        case ..<16.5: .callout
        case ..<19: .body
        case ..<21: .title3
        case ..<25: .title2
        case ..<31: .title1
        default: .largeTitle
        }
    }
}

extension View {
    /// 한 줄로 두되, 손쉬운 사용 큰 글자에서는 잘리지 않게 줄을 바꾼다.
    func singleLine() -> some View { modifier(SingleLine()) }
}

private struct SingleLine: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    func body(content: Content) -> some View {
        content.lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
    }
}

extension View {
    /// 탭 제스처로만 되던 동작을 VoiceOver·음성 명령에서도 누를 수 있는 버튼으로 알린다.
    func accessibleTap(hint: LocalizedStringKey, _ action: @escaping () -> Void) -> some View {
        accessibilityAddTraits(.isButton)
            .accessibilityHint(Text(hint))
            .accessibilityAction(.default, action)
    }
}

extension AnyTransition {
    /// '동작 줄이기'를 켜 두면 미끄러지지 않고 흐려지기만 한다.
    static func motion(_ transition: AnyTransition) -> AnyTransition {
        UIAccessibility.isReduceMotionEnabled ? .opacity : transition
    }
}

extension Color {
    /// 밝은 화면과 어두운 화면에서 다른 색
    init(light: Color, dark: Color) {
        self.init(UIColor { $0.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light) })
    }
}

// MARK: - Language Picker

/// 배울 언어 고르기. 화면 언어는 목록에서 빠진다.
struct LanguageGrid: View {
    @Binding var selection: AppLanguage

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(AppLanguage.learnable) { lang in
                Button { selection = lang } label: {
                    VStack(spacing: 6) {
                        Text(lang.flag).font(.system(size: 34))
                        Text(lang.localizedName)
                            .scaledFont(size: 15, weight: .semibold)
                            .foregroundColor(Brand.ink)
                        if lang.localizedName != lang.endonym {
                            Text(lang.endonym)
                                .scaledFont(size: 11)
                                .foregroundColor(Brand.sub)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Brand.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(selection == lang ? Brand.nila : Color.clear, lineWidth: 2.5)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == lang ? .isSelected : [])
            }
        }
    }
}

/// 홈 머리말의 국기를 누르면 뜨는 언어 바꾸기 시트
struct LanguagePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(LanguagePrefs.learningKey, store: LanguagePrefs.defaults) private var learningRaw = ""
    @State private var selection = AppLanguage.learning

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("무슨 언어를 연습할까요?")
                        .scaledFont(size: 22, weight: .bold)
                    Text("언어마다 내 표현·내 시나리오·단어장이 따로 저장돼요. 언제든 다시 바꿀 수 있어요.")
                        .scaledFont(size: 13)
                        .foregroundColor(Brand.sub)
                    LanguageGrid(selection: $selection)
                        .padding(.top, 4)
                }
                .padding(20)
            }
            .background(Brand.paper)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("바꾸기", systemImage: "checkmark") {
                        learningRaw = selection.rawValue
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selection == AppLanguage.learning && LanguagePrefs.hasChosenLearning)
                }
            }
        }
    }
}
