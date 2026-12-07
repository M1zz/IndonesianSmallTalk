import SwiftUI

/// 장면 하나. 듣는 말(쪽빛, 앞쪽)과 내 말(주황, 뒤쪽) 한 쌍이 먼저 보이고,
/// 연습 방식 셋(발음만 · 대본 · 듣기만)이 한 줄씩, 맨 아래 "말문 열기" 가 기본 연습이다.
struct SceneView: View {
    let scenario: ConversationScenario
    /// 하루 코스의 장면이면 그 칸 (끝내면 코스 진행에 적는다)
    var stop: JourneyStop? = nil
    var number: Int? = nil

    @EnvironmentObject var journeyProgress: JourneyProgressStore
    @StateObject private var launcher = JourneyLauncher()

    /// 첫 마디와 그 대답. 누가 먼저 말하든 듣는 말 하나와 내 말 하나를 고른다.
    private var heard: ConversationNode? {
        scenario.root.speaker == .other ? scenario.root : scenario.root.children.first { $0.speaker == .other }
    }
    private var mine: ConversationNode? {
        scenario.root.speaker == .me ? scenario.root : scenario.root.children.first { $0.speaker == .me }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    caption
                        .scaledFont(size: 12, design: .monospaced)
                        .foregroundColor(Brand.sub)
                    Text((stop?.placeKo ?? scenario.titleKo).bidiIsolated)
                        .scaledFont(size: 24, weight: .heavy)
                        .foregroundColor(Brand.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                .multilineTextAlignment(.leading)

                VStack(spacing: 12) {
                    if scenario.root.speaker == .me {
                        if let mine { line(mine, isMine: true) }
                        if let heard { line(heard, isMine: false) }
                    } else {
                        if let heard { line(heard, isMine: false) }
                        if let mine { line(mine, isMine: true) }
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 18)

                NavigationLink { PronunciationPracticeView(scenario: scenario) } label: {
                    LineRow(title: Text("발음만 연습하기"), subtitle: Text("듣고 따라 말하면 점수를 알려 줘요"))
                }
                NavigationLink { ScriptView(scenario: scenario) } label: {
                    LineRow(title: Text("대본으로 읽기"), subtitle: Text("대화 전체를 메신저처럼 읽고 들어요"))
                }
                NavigationLink { DriveModeView() } label: {
                    LineRow(title: Text("듣기만 하기"), subtitle: Text("퇴근길 모드"))
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                if let stop { launcher.start(stop) } else { launcher.start(scenario) }
            } label: {
                Text("말문 열기")
            }
            .buttonStyle(MalmunPrimaryButtonStyle())
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(Brand.sheet)
        }
        .background(Brand.sheet)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .journeyPractice(launcher, progress: journeyProgress)
    }

    private var caption: Text {
        if let stop, let number {
            return Text(verbatim: "\(stop.time) · ") + Text("\(number)번째 장면")
        }
        return Text(scenario.title.bidiIsolated)
    }

    /// 말 한 마디. 색 띠와 이름표로 누구 말인지 가른다 (색만으로 가르지 않는다).
    private func line(_ node: ConversationNode, isMine: Bool) -> some View {
        let edge: Alignment = isMine ? .trailing : .leading
        return VStack(alignment: isMine ? .trailing : .leading, spacing: 2) {
            Text(isMine ? LocalizedStringKey("내 말") : LocalizedStringKey("듣는 말"))
                .scaledFont(size: 12, weight: .bold)
                .foregroundColor(isMine ? Brand.orangeText : Brand.nila)
            Text(node.text.bidiIsolated)
                .scaledFont(size: 16, weight: .bold)
                .foregroundColor(Brand.ink)
            if !node.meaning.isEmpty {
                Text(node.meaning.bidiIsolated)
                    .scaledFont(size: 13)
                    .foregroundColor(Brand.sub)
            }
        }
        .multilineTextAlignment(isMine ? .trailing : .leading)
        .padding(isMine ? .trailing : .leading, 12)
        .frame(maxWidth: .infinity, alignment: edge)
        .overlay(alignment: edge) {
            Rectangle().fill(isMine ? Brand.orange : Brand.nila).frame(width: 3)
        }
        .accessibilityElement(children: .combine)
    }
}
