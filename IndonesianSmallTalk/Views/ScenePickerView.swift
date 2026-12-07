import SwiftUI

/// 다른 장면 고르기. 홈에서 빠진 구역이 여기 한 줄씩 모인다:
/// 다른 하루 코스(고르면 홈의 시각표가 그 코스로 바뀐다) · 주간 시간표 · 기본 시나리오 · 상황별 회화.
struct ScenePickerView: View {
    /// 지금 홈에 걸린 하루 코스
    var currentCourseID: String? = nil
    var onPickCourse: (JourneyCourse) -> Void = { _ in }

    private let language = AppLanguage.learning
    private var courses: [JourneyCourse] { ScenarioLibrary.courses(for: language) }
    private var smallTalk: [ConversationScenario] { ScenarioLibrary.smallTalk(for: language) }
    private var situations: [ConversationScenario] { ScenarioLibrary.situations(for: language) }
    @ObservedObject private var pro = MalmunPro.shared
    @EnvironmentObject var journeyProgress: JourneyProgressStore
    @EnvironmentObject var sharedScenarioStore: SharedScenarioStore
    @Environment(\.dismiss) private var dismiss
    @State private var category: String?
    @State private var selected: ConversationScenario?
    @State private var showScene = false
    @State private var showTimetable = false
    @State private var addReplyScenario: ConversationScenario?

    private var visibleSituations: [ConversationScenario] {
        guard let category else { return situations }
        return situations.filter { $0.category == category }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if !courses.isEmpty {
                    sectionTitle(Text("하루 코스")) {
                        Button { showTimetable = true } label: {
                            Text("주간 시간표")
                                .scaledFont(size: 13, weight: .bold)
                                .foregroundColor(Brand.nila)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(courses) { courseRow($0) }
                }
                if !smallTalk.isEmpty {
                    sectionTitle(Text("기본 시나리오")) { EmptyView() }
                    ForEach(smallTalk) { scenarioRow($0) }
                }
                if !situations.isEmpty {
                    sectionTitle(Text("상황별 회화")) { EmptyView() }
                    categoryChips
                    ForEach(visibleSituations) { scenarioRow($0) }
                }
            }
            .padding(.bottom, 24)
        }
        .background(Brand.sheet)
        .navigationTitle("다른 장면 고르기")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showScene) {
            if let selected { SceneView(scenario: selected) }
        }
        .navigationDestination(isPresented: $showTimetable) {
            JourneyTimetableView()
        }
        .sheet(item: $addReplyScenario) { scenario in
            AddUserReplyView(
                parentNodeId: scenario.root.id,
                nextSpeaker: scenario.root.speaker == .me ? .other : .me,
                sharedScenario: sharedScenarioStore.allScenarios.first { $0.id == scenario.id }
            )
        }
    }

    private func sectionTitle<Trailing: View>(_ title: Text, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(spacing: 8) {
            title
                .scaledFont(size: 16, weight: .bold)
                .foregroundColor(Brand.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            trailing()
        }
        .frame(minHeight: 44)
        .padding(.horizontal, 20)
        .padding(.top, 14)
    }

    private func courseRow(_ course: JourneyCourse) -> some View {
        let isCurrent = course.id == currentCourseID
        return Button {
            onPickCourse(course)
            dismiss()
        } label: {
            LineRow(title: Text(course.titleKo.bidiIsolated),
                    subtitle: Text(verbatim: "\(course.dayLabelKo) · ") + Text("\(course.stopCount)개 장면")) {
                Text(verbatim: "\(journeyProgress.doneCount(in: course))/\(course.stopCount)")
                    .scaledFont(size: 13, design: .monospaced)
                    .foregroundColor(Brand.sub)
                if isCurrent {
                    Image(systemName: "checkmark")
                        .scaledFont(size: 13, weight: .bold)
                        .foregroundColor(Brand.nila)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private func scenarioRow(_ scenario: ConversationScenario) -> some View {
        let locked = pro.isLocked(scenario)
        return Button {
            if pro.canOpen(scenario) { selected = scenario; showScene = true }
        } label: {
            LineRow(title: Text(scenario.title.bidiIsolated), subtitle: Text(scenario.titleKo.bidiIsolated)) {
                if locked {
                    Image(systemName: "lock.fill")
                        .scaledFont(size: 12, weight: .bold)
                        .foregroundColor(Brand.sub)
                        .accessibilityLabel(Text(verbatim: "Pro"))
                } else {
                    LineRowChevron()
                }
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
        .contextMenu {
            Button {
                if pro.canOpen(scenario) { addReplyScenario = scenario }
            } label: {
                Label(scenario.root.speaker == .me ? String(localized: "상대방 대답 추가하기") : String(localized: "내 대답 추가하기"),
                      systemImage: "plus.bubble")
            }
        }
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: String(localized: "전체"), id: nil)
                ForEach(SituationLibrary.categories) { cat in
                    chip(title: cat.name, id: cat.id, locked: pro.isLocked(category: cat.id))
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 10)
    }

    private func chip(title: String, id: String?, locked: Bool = false) -> some View {
        let isOn = category == id
        return Button { category = id } label: {
            HStack(spacing: 4) {
                Text(title).scaledFont(size: 13, weight: .bold)
                if locked {
                    Image(systemName: "lock.fill")
                        .scaledFont(size: 9, weight: .bold)
                        .accessibilityLabel(Text(verbatim: "Plus"))
                }
            }
            .foregroundColor(isOn ? Brand.sheet : Brand.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(isOn ? Brand.ink : Color.clear, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(isOn ? Brand.ink : Brand.line, lineWidth: 1))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
