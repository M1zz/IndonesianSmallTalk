//
//  새 디자인을 모두에게 내는 배포에서 이 파일을 지운다.
//
//  디자인을 바꾸기 전의 홈과 하루 코스 카드.
//  설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기(`design.new`)를 켜지 않았을 때 보인다.
//  짜임만 옛 것이고 색은 새 colorset(Brand)을 쓴다.
//

import CloudKit
import SwiftUI
import LeeoKit

/// 지금 홈: 쪽빛 머리띠 아래로 하루 코스 카드 · 함께 보는 · 내 스몰토크 · AI 시나리오가 한 화면에 이어진다.
struct LegacyHomeView: View {
    private let language = AppLanguage.learning
    private var smallTalkScenarios: [ConversationScenario] { ScenarioLibrary.smallTalk(for: language) }
    private var situationScenarios: [ConversationScenario] { ScenarioLibrary.situations(for: language) }
    private var courses: [JourneyCourse] { ScenarioLibrary.courses(for: language) }
    @State private var situationCategory: String? = nil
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
    @StateObject private var journeyLauncher = JourneyLauncher()
    @State private var selectedAIScenario: AIScenario?
    @State private var showPractice = false
    @State private var showVoicePractice = false
    @State private var showAIDetail = false
    @State private var sharePayload: SharePayload?
    @State private var shareError: String?
    @State private var isSharingUserScenario = false
    @State private var isStoppingShare = false
    @State private var addReplyScenario: ConversationScenario?

    /// 스크린샷을 찍을 때는 시뮬레이터의 'iCloud 로그인 필요' 안내를 숨긴다
    private static var hidesSyncErrors: Bool {
        #if DEBUG
        return ScreenshotScene.isActive
        #else
        return false
        #endif
    }

    struct SharePayload: Identifiable {
        let id = UUID()
        let share: CKShare
        let container: CKContainer
    }

    private var sharedScenarios: [SharedScenario] {
        sharedScenarioStore.allScenarios.filter { $0.language == language }
    }

    private var aiScenarios: [AIScenario] {
        aiScenarioStore.scenarios.filter { $0.language == language }
    }

    private var visibleSituations: [ConversationScenario] {
        guard let situationCategory else { return situationScenarios }
        return situationScenarios.filter { $0.category == situationCategory }
    }

    private var unsharedUserScenarios: [UserScenario] {
        userScenarioStore.scenarios.filter {
            !sharedScenarioStore.myScenarioIDs.contains($0.id)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VoiceHintCard()
                    .padding(.horizontal, 18)
                    .padding(.top, 14)

                if !courses.isEmpty { journeySection }
                sharedSection
                myScenarioSection
                aiScenarioSection
                PracticeToolsSection()
                builtinSection
                situationSection
            }
        }
        .background(Brand.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if pro.plansOnSale && pro.tier < .pro {
                    Button { pro.showGeneralPaywall = true } label: {
                        Label {
                            Text(verbatim: "Pro")
                        } icon: {
                            Image(systemName: "crown.fill")
                        }
                        .labelStyle(.titleAndIcon)
                    }
                    .accessibilityLabel(Text("말문 Pro 보기"))
                }
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel(Text("설정"))
            }
        }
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
        .journeyPractice(journeyLauncher, progress: journeyProgress)
        .navigationDestination(isPresented: $showAIDetail) {
            if let ai = selectedAIScenario {
                AIScenarioDetailView(aiScenario: ai)
            }
        }

        .sheet(item: $addReplyScenario) { scenario in
            AddUserReplyView(
                parentNodeId: scenario.root.id,
                nextSpeaker: scenario.root.speaker == .me ? .other : .me,
                sharedScenario: sharedScenarioStore.allScenarios.first { $0.id == scenario.id }
            )
        }
        .sheet(item: $sharePayload) { payload in
            CloudKitShareSheet(share: payload.share, container: payload.container) {
                Task { await sharedScenarioStore.refresh() }
            }
            .ignoresSafeArea()
        }
        .alert("공유 실패", isPresented: Binding(
            get: { shareError != nil },
            set: { if !$0 { shareError = nil } }
        )) {
            Button("확인", role: .cancel) { shareError = nil }
        } message: {
            Text(shareError ?? "")
        }
        .overlay {
            if isSharingUserScenario || isStoppingShare {
                ZStack {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(1.4)
                            .tint(.white)
                        (isSharingUserScenario ? Text("iCloud에 업로드 중…") : Text("공유를 해제하는 중…"))
                            .scaledFont(size: 17, weight: .medium)
                            .foregroundColor(.white)
                    }
                    .padding(28)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .refreshable {
            await sharedScenarioStore.refresh()
            await sharedReplyStore.refresh(forScenarios: sharedScenarioStore.allScenarios)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    @ViewBuilder
    private var sharedSection: some View {
        if !sharedScenarios.isEmpty || (sharedScenarioStore.lastError != nil && !Self.hidesSyncErrors) {
            sharedSectionHeader
            VStack(spacing: 14) {
                ForEach(sharedScenarios) { shared in
                    ScenarioCard(
                        scenario: shared.toScenario(),
                        isUserAdded: false,
                        badge: shared.ownedByMe ? .sharedByMe : .sharedByFriend,
                        onTap: {
                            selectedScenario = shared.toScenario()
                            showPractice = true
                        },
                        onVoiceTap: {
                            selectedScenario = shared.toScenario()
                            showVoicePractice = true
                        },
                        onAddReply: { addReplyScenario = shared.toScenario() },
                        onShare: shared.ownedByMe ? { shareScenario(id: shared.id) } : nil,
                        onStopShare: shared.ownedByMe ? { stopSharedScenario(shared) } : nil,
                        onDelete: shared.ownedByMe ? { deleteSharedScenario(shared) } : nil
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            if let err = sharedScenarioStore.lastError, !Self.hidesSyncErrors {
                Text(err)
                    .font(.body)
                    .foregroundColor(Brand.orangeText)
                    .padding(.horizontal, 18)
                    .padding(.top, 4)
            }
        }
    }

    private var journeySection: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "calendar.day.timeline.left")
                    .scaledFont(size: 12)
                    .foregroundColor(Brand.nila)
                Text("하루 코스").accessibilityAddTraits(.isHeader)
                    .scaledFont(size: 17, weight: .bold)
                    .foregroundColor(Brand.ink)
                Spacer()
                Button { showTimetable = true } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "square.grid.3x3")
                            .scaledFont(size: 10, weight: .semibold)
                        Text("주간 시간표")
                            .scaledFont(size: 17, weight: .semibold)
                    }
                    .foregroundColor(Brand.nila)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)

            VStack(spacing: 14) {
                ForEach(courses) { course in
                    LegacyJourneyCourseCard(course: course) { selectedCourse = course }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
    }

    @ViewBuilder
    private var aiScenarioSection: some View {
        if !aiScenarios.isEmpty {
            HStack(spacing: 6) {
                Image(systemName: "sparkles").scaledFont(size: 12).foregroundColor(Brand.nila)
                Text("AI 생성 시나리오").accessibilityAddTraits(.isHeader).scaledFont(size: 17, weight: .bold).foregroundColor(Brand.ink)
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            VStack(spacing: 14) {
                ForEach(aiScenarios) { ai in
                    AIScenarioCard(
                        ai: ai,
                        onStudyTap: { selectedAIScenario = ai; showAIDetail = true },
                        onPracticeTap: { selectedScenario = ai.toScenario(); showPractice = true },
                        onVoiceTap: { selectedScenario = ai.toScenario(); showVoicePractice = true },
                        onDelete: { aiScenarioStore.delete(id: ai.id) }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
    }

    @ViewBuilder
    private var builtinSection: some View {
        if !smallTalkScenarios.isEmpty {
            HStack {
                Text("기본 시나리오").accessibilityAddTraits(.isHeader).scaledFont(size: 17, weight: .bold).foregroundColor(Brand.ink)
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
                Text("상황별 회화").accessibilityAddTraits(.isHeader).scaledFont(size: 17, weight: .bold).foregroundColor(Brand.ink)
                Spacer()
                Text("\(visibleSituations.count)")
                    .scaledFont(size: 17, weight: .semibold)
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
                if let icon { Text(icon).scaledFont(size: 17) }
                Text(title).scaledFont(size: 17, weight: .semibold)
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

    @ViewBuilder
    private var myScenarioSection: some View {
        if !unsharedUserScenarios.isEmpty {
            HStack {
                Text("내 스몰토크").accessibilityAddTraits(.isHeader)
                    .scaledFont(size: 17, weight: .bold)
                    .foregroundColor(Brand.ink)
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)

            VStack(spacing: 14) {
                ForEach(unsharedUserScenarios) { userScenario in
                    ScenarioCard(
                        scenario: userScenario.toScenario(),
                        isUserAdded: true,
                        onTap: {
                            selectedScenario = userScenario.toScenario()
                            showPractice = true
                        },
                        onVoiceTap: {
                            selectedScenario = userScenario.toScenario()
                            showVoicePractice = true
                        },
                        onAddReply: { addReplyScenario = userScenario.toScenario() },
                        onShare: { shareUserScenario(userScenario) },
                        onDelete: { userScenarioStore.delete(id: userScenario.id) }
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
    }

    private var sharedSectionHeader: some View {
        HStack(spacing: 6) {
            Image(systemName: "person.2.fill")
                .scaledFont(size: 12)
                .foregroundColor(Brand.nila)
            Text("함께 보는 스몰토크").accessibilityAddTraits(.isHeader)
                .scaledFont(size: 17, weight: .bold)
                .foregroundColor(Brand.ink)
            Spacer()
            if sharedScenarioStore.isLoading {
                ProgressView().scaleEffect(0.7)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 22)
    }

    // 이미 CloudKit에 올라간 SharedScenario 공유 (내가 공유한 항목 재공유)
    private func shareScenario(id: UUID) {
        guard pro.allows(.share) else { return pro.showPaywall(.share) }
        Task {
            do {
                let (share, container) = try await CloudKitService.shared.createShare(for: id)
                sharePayload = SharePayload(share: share, container: container)
            } catch {
                shareError = error.localizedDescription
            }
        }
    }

    private func deleteSharedScenario(_ shared: SharedScenario) {
        Task { await sharedScenarioStore.delete(id: shared.id) }
    }

    // 이미 SharedScenario로 올라간 것의 공유 해제 (sharedSection에서 호출)
    private func stopSharedScenario(_ shared: SharedScenario) {
        Task {
            isStoppingShare = true
            defer { isStoppingShare = false }
            let ok = await sharedScenarioStore.stopSharing(id: shared.id)
            if !ok { shareError = sharedScenarioStore.lastError }
        }
    }

    // 공유 해제 — CKShare 삭제 + CloudKit 레코드 삭제
    private func stopSharingUserScenario(_ userScenario: UserScenario) {
        Task {
            isStoppingShare = true
            defer { isStoppingShare = false }
            let ok = await sharedScenarioStore.stopSharing(id: userScenario.id)
            if !ok { shareError = sharedScenarioStore.lastError ?? String(localized: "공유 해제에 실패했어요.") }
        }
    }

    // 로컬 UserScenario → CloudKit 업로드 후 공유
    private func shareUserScenario(_ userScenario: UserScenario) {
        // 친구와 나누기는 Pro. 공유 해제 · 지우기 · 받은 시나리오 보기는 늘 열려 있다.
        guard pro.allows(.share) else { return pro.showPaywall(.share) }
        Task {
            isSharingUserScenario = true
            defer { isSharingUserScenario = false }

            // 1. SharedScenario로 변환해서 CloudKit에 저장
            let shared = SharedScenario(
                id: userScenario.id,
                title: userScenario.title,
                titleKo: userScenario.titleKo,
                description: userScenario.description,
                emoji: userScenario.emoji,
                difficultyRaw: userScenario.difficultyRaw,
                openerSpeakerIsOther: userScenario.openerSpeakerIsOther,
                openingIndonesian: userScenario.openingIndonesian,
                openingKorean: userScenario.openingKorean,
                openingRomanization: userScenario.openingRomanization,
                createdAt: userScenario.createdAt,
                languageCode: userScenario.language.rawValue,
                ownedByMe: true
            )

            let ok = await sharedScenarioStore.add(shared)
            guard ok else {
                shareError = sharedScenarioStore.lastError ?? String(localized: "iCloud 저장에 실패했어요.")
                return
            }

            // 2. CKShare 생성 후 공유 시트 표시
            do {
                let (share, container) = try await CloudKitService.shared.createShare(for: userScenario.id)
                sharePayload = SharePayload(share: share, container: container)
            } catch {
                shareError = error.localizedDescription
            }
        }
    }
}

// MARK: - Course Card (홈 화면)

struct LegacyJourneyCourseCard: View {
    let course: JourneyCourse
    @EnvironmentObject var progress: JourneyProgressStore
    let onTap: () -> Void

    private var doneCount: Int { progress.doneCount(in: course) }
    private var ratio: Double { progress.progress(in: course) }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Brand.nila.opacity(0.12))
                            .frame(width: 54, height: 54)
                        Text(course.emoji).font(.system(size: 28))
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(course.titleKo.bidiIsolated)
                            .scaledFont(size: 17, weight: .bold)
                            .foregroundColor(Brand.ink)
                            .singleLine()
                        Text(course.dayLabelKo)
                            .scaledFont(size: 17)
                            .foregroundColor(Brand.sub)
                            .singleLine()
                        // 글자가 커져 한 줄에 안 들어가면 장면 수를 아랫줄로 내린다.
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 5) {
                                Label(course.timeRange, systemImage: "clock").lineLimit(1)
                                Text("·")
                                Text("\(course.stopCount)개 장면").lineLimit(1)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Label(course.timeRange, systemImage: "clock").lineLimit(1)
                                Text("\(course.stopCount)개 장면")
                            }
                        }
                        .scaledFont(size: 17, weight: .medium)
                        .foregroundColor(Brand.sub)
                        .padding(.top, 2)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward")
                        .scaledFont(size: 12, weight: .semibold)
                        .foregroundColor(Brand.sub)
                }

                Text(course.description)
                    .scaledFont(size: 17)
                    .foregroundColor(Brand.sub)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                // ── 타임테이블 미리보기 (배운 칸은 초록)
                HStack(spacing: 0) {
                    ForEach(Array(course.stops.enumerated()), id: \.element.id) { idx, stop in
                        VStack(spacing: 4) {
                            ZStack {
                                Circle()
                                    .fill(progress.isDone(stop.id)
                                          ? Brand.orange.opacity(0.18)
                                          : Brand.chip)
                                    .frame(width: 40, height: 40)
                                if progress.isDone(stop.id) {
                                    Circle()
                                        .strokeBorder(Brand.orange.opacity(0.5), lineWidth: 1.5)
                                        .frame(width: 40, height: 40)
                                }
                                Text(stop.emoji).font(.system(size: 21))
                            }
                            Text(stop.time)
                                .scaledFont(size: 17, weight: .medium)
                                .lineLimit(1)
                                .fixedSize()
                                .foregroundColor(progress.isDone(stop.id) ? Brand.orangeText : Brand.sub)
                        }
                        if idx < course.stops.count - 1 {
                            Rectangle()
                                .fill(Brand.sub.opacity(0.35))
                                .frame(height: 1)
                                .padding(.bottom, 18)
                        }
                    }
                }
                // 아래 '배운 수/전체' 가 같은 내용을 읽어 준다
                .accessibilityHidden(true)

                // ── 진행률
                HStack(spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Brand.chip)
                            Capsule()
                                .fill(doneCount == course.stopCount ? Brand.orange : Brand.nila)
                                .frame(width: max(0, geo.size.width * ratio))
                        }
                    }
                    .frame(height: 5)

                    Text("\(doneCount)/\(course.stopCount)")
                        .scaledFont(size: 17, weight: .bold)
                        .foregroundColor(doneCount == course.stopCount ? Brand.orangeText : Brand.sub)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Brand.card)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Brand.line, lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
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
                            .scaledFont(size: 17)
                            .foregroundColor(Brand.sub)
                            .singleLine()
                        Text(scenario.description.bidiIsolated)
                            .scaledFont(size: 17)
                            .foregroundColor(Brand.sub)
                            .lineLimit(2)
                        // 딱지 둘이 한 줄에 안 들어가면 아래로 쌓는다. 폭을 고집하면 카드가, 그리고 홈 전체가 화면보다 넓어진다.
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 5) { badges }
                            VStack(alignment: .leading, spacing: 5) { badges }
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
                        .scaledFont(size: 17, weight: .medium)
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

    @ViewBuilder
    private var badges: some View {
        Text(scenario.difficulty.labelKo)
            .scaledFont(size: 17, weight: .bold)
            .lineLimit(1)
            .foregroundColor(Brand.sub)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Brand.chip)
            .cornerRadius(5)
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

    private func badgeChip(text: String, color: Color, icon: String? = nil) -> some View {
        HStack(spacing: 3) {
            if let icon {
                Image(systemName: icon).scaledFont(size: 8, weight: .bold)
            }
            Text(text).scaledFont(size: 17, weight: .bold).lineLimit(1)
        }
        .foregroundColor(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.12))
        .cornerRadius(5)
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
                                .scaledFont(size: 17, weight: .bold)
                                .foregroundColor(Brand.ink)
                                .singleLine()
                            Image(systemName: "sparkles")
                                .scaledFont(size: 10)
                                .foregroundColor(Brand.nila)
                        }
                        Text(ai.title.bidiIsolated)
                            .scaledFont(size: 17)
                            .foregroundColor(Brand.sub)
                        HStack(spacing: 8) {
                            Label("\(ai.vocabulary.count) 단어", systemImage: "textbook")
                                .scaledFont(size: 17, weight: .medium)
                                .foregroundColor(Brand.sub)
                            Label("\(ai.grammarPoints.count) 문법", systemImage: "book.pages")
                                .scaledFont(size: 17, weight: .medium)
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
                        .scaledFont(size: 17, weight: .semibold)
                        .foregroundColor(Brand.nila)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)

                Divider().frame(height: 20)

                Button(action: onVoiceTap) {
                    Label("음성", systemImage: "mic.fill")
                        .scaledFont(size: 17, weight: .semibold)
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
