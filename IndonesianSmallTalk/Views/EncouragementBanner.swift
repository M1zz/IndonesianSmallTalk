import SwiftUI

/// 입력 폼에서 사용자 직접 입력을 격려하는 작은 배너.
/// 다양한 변형을 두고 폼별로 골라 쓰기.
struct EncouragementBanner: View {
    enum Tone {
        case phrase     // 표현 추가/수정
        case scenario   // 시나리오 추가/수정
        case reply      // 응답 추가
    }

    let tone: Tone

    private var icon: String {
        switch tone {
        case .phrase: return "✍️"
        case .scenario: return "🌱"
        case .reply: return "💭"
        }
    }

    private var title: String {
        switch tone {
        case .phrase: return String(localized: "직접 적는 이 시간이 학습이에요")
        case .scenario: return String(localized: "첫 마디 한 줄로 트리가 시작돼요")
        case .reply: return String(localized: "어떤 답이 나올 수 있을까 떠올려보세요")
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Text(icon).scaledFont(size: 20)
            Text(title)
                .scaledFont(size: 12, weight: .bold)
                .foregroundColor(Color(red: 0.85, green: 0.50, blue: 0.0))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.orange.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(Color.orange.opacity(0.3), lineWidth: 0.8)
                )
        )
    }
}
