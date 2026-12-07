import SwiftUI
import LeeoKit

/// 홈. 역의 출발 시각표처럼 **지금 하루 코스의 장면들**이 한 줄씩 서고, 다음 장면 한 줄만 주황이다.
/// 단추는 "말문 열기" 하나. 다른 코스 · 기본 시나리오 · 상황별 회화는 "다른 장면 고르기" 안에 있다.
/// 하루 코스가 없는 언어에서는 상황별 회화의 한 분류가 시각표 자리에 선다.
struct HomeView: View {
    private let language = AppLanguage.learning
    private var courses: [JourneyCourse] { ScenarioLibrary.courses(for: language) }
    @ObservedObject private var pro = MalmunPro.shared
    @ObservedObject private var history = PracticeHistoryStore.shared
    @EnvironmentObject var journeyProgress: JourneyProgressStore
    @StateObject private var launcher = JourneyLauncher()
    /// "다른 장면 고르기" 에서 고른 하루 코스. 비어 있으면 하던 코스를 잇는다.
    @AppStorage private var pickedCourseID: String
    @State private var opened: AgendaLine?
    @State private var showPicker = false

    init() {
        _pickedCourseID = AppStorage(wrappedValue: "", "home.course.\(AppLanguage.learning.rawValue)")
    }

    /// 시각표의 한 줄
    struct AgendaLine: Identifiable {
        let id: String
        /// 하루 코스의 시각. 상황별 회화에는 없다
        let time: String?
        let name: String
        let scenario: ConversationScenario
        let stop: JourneyStop?
        let done: Bool
    }

    private struct Agenda {
        let kind: Text
        let title: String
        let lines: [AgendaLine]
        let next: AgendaLine
        let nextMinutes: Int
    }

    /// 고른 코스가 먼저, 없으면 하다 만 코스, 아직 안 끝낸 첫 코스, 다 끝냈으면 첫 코스.
    private var todayCourse: JourneyCourse? {
        courses.first { $0.id == pickedCourseID }
            ?? courses.first { (1..<$0.stopCount).contains(journeyProgress.doneCount(in: $0)) }
            ?? courses.first { journeyProgress.doneCount(in: $0) < $0.stopCount }
            ?? courses.first
    }

    private var agenda: Agenda? {
        if let course = todayCourse {
            let lines = course.stops.map {
                AgendaLine(id: $0.id, time: $0.time, name: $0.placeKo, scenario: $0.scenario,
                           stop: $0, done: journeyProgress.isDone($0.id))
            }
            guard let next = lines.first(where: { !$0.done }) ?? lines.first else { return nil }
            return Agenda(kind: Text("하루 코스"), title: course.titleKo, lines: lines, next: next,
                          nextMinutes: next.stop?.estimatedMinutes ?? 1)
        }
        // 아직 안 해 본 첫 상황과 같은 분류의 장면들
        let practiced = Set(history.records(for: language).map(\.scenarioKey))
        let open = ScenarioLibrary.situations(for: language).filter { !pro.isLocked($0) }
        guard let target = open.first(where: { !practiced.contains($0.key) }) ?? open.first else { return nil }
        let lines = open.filter { $0.category == target.category }.map {
            AgendaLine(id: $0.key, time: nil, name: $0.titleKo, scenario: $0,
                       stop: nil, done: practiced.contains($0.key))
        }
        guard let next = lines.first(where: { $0.id == target.key }) else { return nil }
        let category = SituationLibrary.categories.first { $0.id == target.category }
        return Agenda(kind: Text("상황별 회화"), title: category?.name ?? target.titleKo, lines: lines, next: next,
                      nextMinutes: max(1, Int((Double(target.root.longestPath) * 0.5).rounded(.up))))
    }

    var body: some View {
        ScrollView {
            if let agenda {
                VStack(alignment: .leading, spacing: 0) {
                    header(agenda)
                        .padding(.horizontal, 20)
                        .padding(.top, 14)
                    VStack(spacing: 0) {
                        ForEach(Array(agenda.lines.enumerated()), id: \.element.id) { index, line in
                            row(line, number: index + 1, isNow: line.id == agenda.next.id)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 14)
                    .padding(.bottom, 12)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .background(Brand.sheet)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: Binding(get: { opened != nil }, set: { if !$0 { opened = nil } })) {
            if let line = opened {
                SceneView(scenario: line.scenario, stop: line.stop,
                          number: (agenda?.lines.firstIndex { $0.id == line.id }).map { $0 + 1 })
            }
        }
        .navigationDestination(isPresented: $showPicker) {
            ScenePickerView(currentCourseID: todayCourse?.id) { pickedCourseID = $0.id }
        }
        .journeyPractice(launcher, progress: journeyProgress)
        #if DEBUG
        .onAppear {
            guard ScreenshotScene.opensInPlace else { return }
            if ScreenshotScene.current == .scene { opened = agenda?.next }
            if ScreenshotScene.current == .pick { showPicker = true }
        }
        #endif
    }

    // MARK: 머리말 (배우는 언어 · 코스 이름 · 얼마나 왔는지)

    private func header(_ agenda: Agenda) -> some View {
        let done = agenda.lines.filter(\.done).count
        return VStack(alignment: .leading, spacing: 3) {
            (Text(verbatim: "\(language.flag) \(language.localizedName) · ") + agenda.kind)
                .scaledFont(size: 12, design: .monospaced)
                .foregroundColor(Brand.sub)
            Text(agenda.title.bidiIsolated)
                .scaledFont(size: 24, weight: .heavy)
                .foregroundColor(Brand.ink)
                .accessibilityAddTraits(.isHeader)
            (Text("\(agenda.lines.count)개 장면")
                + Text(verbatim: " · \(done)/\(agenda.lines.count) · ")
                + Text("약 \(agenda.nextMinutes)분"))
                .scaledFont(size: 13)
                .foregroundColor(Brand.sub)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 시각표 한 줄 (누르면 그 장면이 열린다)

    private func row(_ line: AgendaLine, number: Int, isNow: Bool) -> some View {
        Button { opened = line } label: {
            HStack(spacing: 10) {
                if let time = line.time {
                    Text(verbatim: time)
                        .scaledFont(size: 13, weight: isNow ? .bold : .regular, design: .monospaced)
                        .foregroundColor(isNow ? Brand.onOrange : Brand.sub)
                }
                Text(line.name.bidiIsolated)
                    .scaledFont(size: 15, weight: isNow ? .bold : .regular)
                    .foregroundColor(isNow ? Brand.onOrange : line.done ? Brand.sub : Brand.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if isNow {
                    Text("지금")
                        .scaledFont(size: 12, weight: .bold)
                        .foregroundColor(Brand.onOrange)
                } else if line.done {
                    Image(systemName: "checkmark")
                        .scaledFont(size: 13, weight: .bold)
                        .foregroundColor(Brand.nila)
                        .accessibilityLabel(Text("완료"))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 11)
            .frame(minHeight: 48)
            .background(isNow ? Brand.orange : Color.clear, in: RoundedRectangle(cornerRadius: 4))
            .overlay(alignment: .top) {
                if !isNow { Rectangle().fill(Brand.line).frame(height: 1).padding(.horizontal, 10) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("\(number)번째 장면"))
    }

    // MARK: 아래 단추 (말문 열기 하나 · 다른 장면 고르기)

    private var actions: some View {
        VStack(spacing: 2) {
            if let next = agenda?.next {
                Button {
                    if let stop = next.stop { launcher.start(stop) } else { launcher.start(next.scenario) }
                } label: {
                    Text("말문 열기")
                }
                .buttonStyle(MalmunPrimaryButtonStyle())
                .accessibilityHint(Text(next.name))
            }
            Button { showPicker = true } label: {
                HStack(spacing: 4) {
                    Text("다른 장면 고르기")
                    Image(systemName: "chevron.forward")
                        .scaledFont(size: 10, weight: .bold)
                        .accessibilityHidden(true)
                }
                .scaledFont(size: 13, weight: .bold)
                .foregroundColor(Brand.nila)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .background(Brand.sheet)
    }
}

#Preview {
    ContentView()
}
