import SwiftUI
import LeeoKit

/// 홈. 맨 위에 "오늘 이어서" 한 장(쪽빛)과 주요 단추 "말문 열기" 하나.
/// 그 아래로 다른 하루 코스가 한 줄씩, 맨 아래 줄이 '내가 만든 장면'(새 장면 만들기도 거기 있다).
struct HomeView: View {
    private let language = AppLanguage.learning
    private var smallTalkScenarios: [ConversationScenario] { ScenarioLibrary.smallTalk(for: language) }
    private var situationScenarios: [ConversationScenario] { ScenarioLibrary.situations(for: language) }
    private var courses: [JourneyCourse] { ScenarioLibrary.courses(for: language) }
    @State private var situationCategory: String? = nil
    @State private var showLanguagePicker = false
    @State private var showSettings = false
    @ObservedObject private var pro = MalmunPro.shared
    @EnvironmentObject var userScenarioStore: UserScenarioStore
    @EnvironmentObject var sharedScenarioStore: SharedScenarioStore
    @EnvironmentObject var sharedReplyStore: SharedReplyStore
    @EnvironmentObject var aiScenarioStore: AIScenarioStore
    @EnvironmentObject var journeyProgress: JourneyProgressStore
    @State private var selectedScenario: ConversationScenario?
    @State private var selectedCourse: JourneyCourse?
    @State private var showTimetable = false
    @State private var showMyScenes = false
    @StateObject private var journeyLauncher = JourneyLauncher()
    @State private var showPractice = false
    @State private var showVoicePractice = false
    @State private var addReplyScenario: ConversationScenario?

    private var visibleSituations: [ConversationScenario] {
        guard let situationCategory else { return situationScenarios }
        return situationScenarios.filter { $0.category == situationCategory }
    }

    /// 내가 만든 · 함께 보는 · AI 로 만든 장면 수 ('내가 만든 장면' 줄에 적는다)
    private var mySceneCount: Int {
        let shared = sharedScenarioStore.allScenarios.filter { $0.language == language }
        let mine = userScenarioStore.scenarios.filter { !sharedScenarioStore.myScenarioIDs.contains($0.id) }
        let ai = aiScenarioStore.scenarios.filter { $0.language == language }
        return shared.count + mine.count + ai.count
    }

    /// 오늘 이어 갈 코스: 하다 만 코스가 먼저, 없으면 아직 안 끝낸 첫 코스, 다 끝냈으면 첫 코스.
    private var todayCourse: JourneyCourse? {
        courses.first { (1..<$0.stopCount).contains(journeyProgress.doneCount(in: $0)) }
            ?? courses.first { journeyProgress.doneCount(in: $0) < $0.stopCount }
            ?? courses.first
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                topRow

                if let course = todayCourse,
                   let stop = journeyProgress.nextStop(in: course) ?? course.stops.first {
                    todayCard(course: course, stop: stop)
                        .padding(.horizontal, 18)
                        .padding(.top, 6)
                }

                VoiceHintCard()
                    .padding(.horizontal, 18)
                    .padding(.top, 14)

                courseSection
                PracticeToolsSection()
                builtinSection
                situationSection
            }
        }
        .background(Brand.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showPractice) {
            if let scenario = selectedScenario {
                PracticeView(session: PracticeSession(scenario: scenario))
            }
        }
        .navigationDestination(isPresented: $showVoicePractice) {
            if let scenario = selectedScenario {
                VoicePracticeView(session: PracticeSession(scenario: scenario))
            }
        }
        .navigationDestination(item: $selectedCourse) { course in
            JourneyDetailView(course: course)
        }
        .navigationDestination(isPresented: $showTimetable) {
            JourneyTimetableView()
        }
        .navigationDestination(isPresented: $showMyScenes) {
            MyScenesView()
        }
        .journeyPractice(journeyLauncher, progress: journeyProgress)
        .sheet(item: $addReplyScenario) { scenario in
            AddUserReplyView(
                parentNodeId: scenario.root.id,
                nextSpeaker: scenario.root.speaker == .me ? .other : .me,
                sharedScenario: sharedScenarioStore.allScenarios.first { $0.id == scenario.id }
            )
        }
        .refreshable {
            await sharedScenarioStore.refresh()
            await sharedReplyStore.refresh(forScenarios: sharedScenarioStore.allScenarios)
        }
        .sheet(isPresented: $showLanguagePicker) {
            LanguagePickerSheet()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    // MARK: 맨 위 한 줄 (배우는 언어 · Pro · 설정)

    private var topRow: some View {
        HStack(spacing: 8) {
            Button { showLanguagePicker = true } label: {
                HStack(spacing: 8) {
                    Text(language.flag)
                        .font(.system(size: 26))
                    Text(language.localizedName)
                        .scaledFont(size: 20, weight: .bold, design: .rounded)
                        .foregroundColor(Brand.ink)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .scaledFont(size: 11, weight: .semibold)
                        .foregroundColor(Brand.sub)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("배우는 언어 바꾸기, 지금 \(language.localizedName)"))
            .accessibilityInputLabels([Text("배우는 언어"), Text(language.localizedName)])

            Spacer(minLength: 0)

            if pro.plansOnSale && pro.tier < .pro {
                Button { pro.showGeneralPaywall = true } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "crown.fill").scaledFont(size: 11, weight: .bold)
                        Text(verbatim: "Pro").scaledFont(size: 12, weight: .heavy)
                    }
                    .foregroundColor(Brand.nila)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 30)
                    .background(Capsule().fill(Brand.chip))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("말문 Pro 보기"))
            }
            Button(action: { showSettings = true }) {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(Brand.sub)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("설정"))
        }
        .padding(.leading, 18)
        .padding(.trailing, 8)
        .padding(.top, 4)
    }

    // MARK: 오늘 이어서

    private func todayCard(course: JourneyCourse, stop: JourneyStop) -> some View {
        let done = journeyProgress.doneCount(in: course)
        let number = (course.stops.firstIndex { $0.id == stop.id } ?? 0) + 1
        return VStack(alignment: .leading, spacing: 10) {
            // 코스 이름을 누르면 여섯 장면 시간표가 열린다
            Button { selectedCourse = course } label: {
                HStack(spacing: 4) {
                    (Text("오늘 이어서") + Text(verbatim: " · \(course.titleKo.bidiIsolated)"))
                        .scaledFont(size: 13, weight: .bold)
                        .multilineTextAlignment(.leading)
                    Image(systemName: "chevron.forward")
                        .scaledFont(size: 10, weight: .bold)
                    Spacer(minLength: 0)
                }
                .foregroundColor(.white)
                .frame(minHeight: 28)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("하루 타임테이블"))

            (Text("\(number)번째 장면") + Text(verbatim: " · \(stop.placeKo.bidiIsolated) \(stop.emoji)"))
                .scaledFont(size: 20, weight: .bold)
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)

            // 장면 수만큼의 칸. 끝낸 만큼 주황(내가 말한 만큼)이다
            HStack(spacing: 4) {
                ForEach(course.stops) { s in
                    Capsule()
                        .fill(journeyProgress.isDone(s.id) ? Brand.orange : Color.white.opacity(0.28))
                        .frame(height: 6)
                }
            }
            .accessibilityHidden(true)

            (Text(verbatim: "\(done)/\(course.stopCount) · ") + Text("약 \(stop.estimatedMinutes)분"))
                .scaledFont(size: 13, weight: .medium)
                .foregroundColor(.white)

            Button { journeyLauncher.start(stop) } label: {
                Text("말문 열기")
            }
            .buttonStyle(MalmunPrimaryButtonStyle())
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Brand.nilaFill))
    }

    // MARK: 다른 하루 코스 · 내가 만든 장면

    private var courseSection: some View {
        let others = courses.filter { $0.id != todayCourse?.id }
        return VStack(spacing: 0) {
            if !courses.isEmpty {
                HStack(spacing: 6) {
                    (others.isEmpty ? Text("하루 코스") : Text("다른 하루 코스"))
                        .accessibilityAddTraits(.isHeader)
                        .scaledFont(size: 16, weight: .bold)
                        .foregroundColor(Brand.ink)
                    Spacer()
                    Button { showTimetable = true } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "square.grid.3x3")
                                .scaledFont(size: 10, weight: .semibold)
                            Text("주간 시간표")
                                .scaledFont(size: 12, weight: .semibold)
                        }
                        .foregroundColor(Brand.nila)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 14)
            }

            VStack(spacing: 0) {
                ForEach(others) { course in
                    homeRow(emoji: course.emoji,
                            title: course.titleKo.bidiIsolated,
                            subtitle: Text(verbatim: "\(course.dayLabelKo) · ") + Text("\(course.stopCount)개 장면"),
                            trailing: "\(journeyProgress.doneCount(in: course))/\(course.stopCount)") {
                        selectedCourse = course
                    }
                    Divider().overlay(Brand.chip).padding(.leading, 60)
                }
                homeRow(emoji: "✍️",
                        title: String(localized: "내가 만든 장면"),
                        subtitle: Text("\(mySceneCount)개"),
                        trailing: "") {
                    showMyScenes = true
                }
            }
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Brand.card).overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Brand.line, lineWidth: 1)))
            .padding(.horizontal, 18)
            .padding(.top, courses.isEmpty ? 14 : 0)
        }
    }

    private func homeRow(emoji: String, title: String, subtitle: Text, trailing: String,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(emoji)
                    .font(.system(size: 24))
                    .frame(width: 34)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .scaledFont(size: 15, weight: .bold)
                        .foregroundColor(Brand.ink)
                        .multilineTextAlignment(.leading)
                    subtitle
                        .scaledFont(size: 12)
                        .foregroundColor(Brand.sub)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 8)
                if !trailing.isEmpty {
                    Text(verbatim: trailing)
                        .scaledFont(size: 12, weight: .semibold)
                        .monospacedDigit()
                        .foregroundColor(Brand.sub)
                }
                Image(systemName: "chevron.forward")
                    .scaledFont(size: 11, weight: .semibold)
                    .foregroundColor(Brand.sub)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var builtinSection: some View {
        if !smallTalkScenarios.isEmpty {
            HStack {
                Text("기본 시나리오").accessibilityAddTraits(.isHeader).scaledFont(size: 16, weight: .bold).foregroundColor(Brand.ink)
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            VStack(spacing: 14) {
                ForEach(smallTalkScenarios) { scenario in
                    ScenarioCard(
                        scenario: scenario,
                        onTap: { selectedScenario = scenario; showPractice = true },
                        onVoiceTap: { selectedScenario = scenario; showVoicePractice = true },
                        onAddReply: { addReplyScenario = scenario }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
    }

    @ViewBuilder
    private var situationSection: some View {
        if !situationScenarios.isEmpty {
            HStack(spacing: 6) {
                Image(systemName: "map")
                    .scaledFont(size: 12)
                    .foregroundColor(Brand.nila)
                Text("상황별 회화").accessibilityAddTraits(.isHeader).scaledFont(size: 16, weight: .bold).foregroundColor(Brand.ink)
                Spacer()
                Text("\(visibleSituations.count)")
                    .scaledFont(size: 11, weight: .semibold)
                    .foregroundColor(Brand.sub)
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip(title: String(localized: "전체"), icon: nil, id: nil)
                    ForEach(SituationLibrary.categories) { cat in
                        categoryChip(title: cat.name, icon: cat.icon, id: cat.id, locked: pro.isLocked(category: cat.id))
                    }
                }
                .padding(.horizontal, 18)
            }
            .padding(.top, 8)

            LazyVStack(spacing: 14) {
                ForEach(visibleSituations) { scenario in
                    ScenarioCard(
                        scenario: scenario,
                        isLocked: pro.isLocked(scenario),
                        onTap: { if pro.canOpen(scenario) { selectedScenario = scenario; showPractice = true } },
                        onVoiceTap: { if pro.canOpen(scenario) { selectedScenario = scenario; showVoicePractice = true } },
                        onAddReply: { if pro.canOpen(scenario) { addReplyScenario = scenario } }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
        }
        Color.clear.frame(height: 32)
    }

    private func categoryChip(title: String, icon: String?, id: String?, locked: Bool = false) -> some View {
        let selected = situationCategory == id
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { situationCategory = id }
        } label: {
            HStack(spacing: 4) {
                if let icon { Text(icon).scaledFont(size: 12) }
                Text(title).scaledFont(size: 12, weight: .semibold)
                if locked {
                    Image(systemName: "lock.fill")
                        .scaledFont(size: 9, weight: .bold)
                        .foregroundColor(selected ? .white : Brand.sub)
                        .accessibilityLabel(Text(verbatim: "Plus"))
                }
            }
            .foregroundColor(selected ? .white : Brand.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(selected ? Brand.nilaFill : Brand.card))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Scenario Card
enum ScenarioCardBadge {
    case none, userAdded, sharedByMe, sharedByFriend
}

struct ScenarioCard: View {
    let scenario: ConversationScenario
    var isUserAdded: Bool = false
    /// 말문 Pro 로 열리는 시나리오 (누르면 페이월)
    var isLocked: Bool = false
    var badge: ScenarioCardBadge = .none
    let onTap: () -> Void
    let onVoiceTap: () -> Void
    var onAddReply: (() -> Void)? = nil
    var onShare: (() -> Void)? = nil
    var onStopShare: (() -> Void)? = nil
    var onDelete: (() -> Void)? = nil

    private var effectiveBadge: ScenarioCardBadge {
        if badge != .none { return badge }
        return isUserAdded ? .userAdded : .none
    }

    var body: some View {
        HStack(spacing: 0) {
            // 메인 카드 영역 (텍스트 모드)
            Button(action: onTap) {
                HStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Brand.chip)
                            .frame(width: 58, height: 58)
                        Text(scenario.emoji)
                            .font(.system(size: 30))
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(scenario.title.bidiIsolated)
                            .scaledFont(size: 17, weight: .bold)
                            .foregroundColor(Brand.ink)
                            .singleLine()
                            .minimumScaleFactor(0.85)
                        Text(scenario.titleKo.bidiIsolated)
                            .scaledFont(size: 12)
                            .foregroundColor(Brand.sub)
                            .singleLine()
                        Text(scenario.description.bidiIsolated)
                            .scaledFont(size: 11.5)
                            .foregroundColor(Brand.sub)
                            .lineLimit(2)
                        HStack(spacing: 5) {
                            Text(scenario.difficulty.labelKo)
                                .scaledFont(size: 9, weight: .bold)
                                .foregroundColor(Brand.sub)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Brand.chip)
                                .cornerRadius(5)
                                .fixedSize()
                            if isLocked {
                                badgeChip(text: "Pro", color: Brand.nila, icon: "lock.fill")
                            }
                            switch effectiveBadge {
                            case .userAdded:
                                badgeChip(text: String(localized: "내가 만든"), color: Brand.orangeText)
                            case .sharedByMe:
                                badgeChip(text: String(localized: "내가 공유"), color: Brand.orangeText, icon: "person.2.fill")
                            case .sharedByFriend:
                                badgeChip(text: String(localized: "친구가 공유"), color: Brand.nila, icon: "person.2.fill")
                            case .none:
                                EmptyView()
                            }
                        }
                        .padding(.top, 1)
                    }

                    Spacer()
                }
                .padding(16)
            }
            .buttonStyle(PressableButtonStyle())

            // 음성 모드 버튼
            Button(action: onVoiceTap) {
                VStack(spacing: 3) {
                    Image(systemName: "mic.fill")
                        .scaledFont(size: 15)
                        .foregroundColor(Brand.orangeText)
                    Text("음성")
                        .scaledFont(size: 9, weight: .medium)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundColor(Brand.orangeText)
                }
                .frame(width: 48)
                .frame(maxHeight: .infinity)
                .background(Brand.mine)
            }
            .buttonStyle(.plain)
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Brand.card)
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Brand.line, lineWidth: 1))
                
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .contextMenu {
            if let onAddReply {
                Button(action: onAddReply) {
                    Label(
                        scenario.root.speaker == .me ? String(localized: "상대방 대답 추가하기") : String(localized: "내 대답 추가하기"),
                        systemImage: "plus.bubble"
                    )
                }
            }
            if let onShare {
                Button(action: onShare) {
                    Label("친구에게 공유하기", systemImage: "person.2.fill")
                }
            }
            if let onStopShare {
                Button(role: .destructive, action: onStopShare) {
                    Label("공유 끊기", systemImage: "person.2.slash.fill")
                }
            }
            if let onDelete {
                Button(role: .destructive, action: onDelete) {
                    Label("이 스몰토크 삭제", systemImage: "trash")
                }
            }
        }
    }

    private func badgeChip(text: String, color: Color, icon: String? = nil) -> some View {
        HStack(spacing: 3) {
            if let icon {
                Image(systemName: icon).scaledFont(size: 8, weight: .bold)
            }
            Text(text).scaledFont(size: 9, weight: .bold)
        }
        .foregroundColor(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.12))
        .cornerRadius(5)
        .fixedSize()
    }
}

// MARK: - AI Scenario Card

struct AIScenarioCard: View {
    let ai: AIScenario
    let onStudyTap: () -> Void
    let onPracticeTap: () -> Void
    let onVoiceTap: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 메인 영역
            Button(action: onStudyTap) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Brand.nila.opacity(0.10))
                            .frame(width: 58, height: 58)
                        Text(ai.emoji)
                            .font(.system(size: 30))
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Text(ai.titleKo.bidiIsolated)
                                .scaledFont(size: 16, weight: .bold)
                                .foregroundColor(Brand.ink)
                                .singleLine()
                            Image(systemName: "sparkles")
                                .scaledFont(size: 10)
                                .foregroundColor(Brand.nila)
                        }
                        Text(ai.title.bidiIsolated)
                            .scaledFont(size: 12)
                            .foregroundColor(Brand.sub)
                        HStack(spacing: 8) {
                            Label("\(ai.vocabulary.count) 단어", systemImage: "textbook")
                                .scaledFont(size: 10, weight: .medium)
                                .foregroundColor(Brand.sub)
                            Label("\(ai.grammarPoints.count) 문법", systemImage: "book.pages")
                                .scaledFont(size: 10, weight: .medium)
                                .foregroundColor(Brand.sub)
                        }
                        .padding(.top, 1)
                    }

                    Spacer()

                    Image(systemName: "chevron.forward")
                        .scaledFont(size: 12)
                        .foregroundColor(Brand.sub)
                }
                .padding(14)
            }
            .buttonStyle(PressableButtonStyle())

            // 하단 액션 바
            Divider().padding(.horizontal, 14)
            HStack(spacing: 0) {
                Button(action: onPracticeTap) {
                    Label("대화 연습", systemImage: "bubble.left.and.right.fill")
                        .scaledFont(size: 12, weight: .semibold)
                        .foregroundColor(Brand.nila)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)

                Divider().frame(height: 20)

                Button(action: onVoiceTap) {
                    Label("음성", systemImage: "mic.fill")
                        .scaledFont(size: 12, weight: .semibold)
                        .foregroundColor(Brand.orangeText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
            }
            .background(Brand.nila.opacity(0.04))
        }
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Brand.card)
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Brand.line, lineWidth: 1))
                
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("삭제", systemImage: "trash")
            }
        }
    }
}

#Preview {
    ContentView()
}
