import CloudKit
import SwiftUI

/// 내가 만든 장면 (내 표현 탭의 두 번째 칸). 함께 보는 · 내가 만든 · AI 로 만든 장면이 한 목록에 서고,
/// 만드는 길 넷(AI · 직접 · 대화 가져오기 · 학습 노트 가져오기)이 그 아래 한곳에 모인다.
/// 공유하기 · 공유 끊기 · 대답 추가 · 지우기는 줄을 길게 누르면 나온다.
struct MyScenesView: View {
    private let language = AppLanguage.learning
    @ObservedObject private var pro = MalmunPro.shared
    @EnvironmentObject var userScenarioStore: UserScenarioStore
    @EnvironmentObject var sharedScenarioStore: SharedScenarioStore
    @EnvironmentObject var sharedReplyStore: SharedReplyStore
    @EnvironmentObject var aiScenarioStore: AIScenarioStore
    @State private var selectedScenario: ConversationScenario?
    @State private var selectedAIScenario: AIScenario?
    @State private var showScene = false
    @State private var showAIDetail = false
    @State private var showAddScenario = false
    @State private var showGenerateScenario = false
    @State private var showConversationImport = false
    @State private var showNoteImport = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// 중국 본토 계정이면 AI 생성 메뉴를 감춘다(`ChinaMainlandGate`). 확인 전에는 안 보인다.
    @State private var aiAllowed = false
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

    private var unsharedUserScenarios: [UserScenario] {
        userScenarioStore.scenarios.filter {
            !sharedScenarioStore.myScenarioIDs.contains($0.id)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                sharedRows
                myRows
                aiRows
                if let err = sharedScenarioStore.lastError, !Self.hidesSyncErrors {
                    Label(err, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundColor(Brand.bad)
                        .padding(.top, 8)
                }
                makeSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Brand.sheet)
        .navigationTitle("내가 만든 장면")
        .navigationBarTitleDisplayMode(.inline)
        .task { aiAllowed = await ChinaMainlandGate.allowsAIGeneration() }
        .navigationDestination(isPresented: $showScene) {
            if let selectedScenario { SceneView(scenario: selectedScenario) }
        }
        .navigationDestination(isPresented: $showAIDetail) {
            if let ai = selectedAIScenario {
                AIScenarioDetailView(aiScenario: ai)
            }
        }
        .sheet(isPresented: $showAddScenario) {
            AddScenarioView()
        }
        .sheet(isPresented: $showGenerateScenario) {
            GenerateScenarioView()
                .environmentObject(aiScenarioStore)
        }
        .sheet(isPresented: $showConversationImport) {
            ScenarioImportView()
        }
        .sheet(isPresented: $showNoteImport) {
            StudyNoteImportView()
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
                            .scaledFont(size: 14, weight: .medium)
                            .foregroundColor(.white)
                    }
                    .padding(28)
                    .background(Brand.deep, in: RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .refreshable {
            await sharedScenarioStore.refresh()
            await sharedReplyStore.refresh(forScenarios: sharedScenarioStore.allScenarios)
        }
    }

    // MARK: 목록 (한 줄이 한 장면)

    private func open(_ scenario: ConversationScenario) {
        selectedScenario = scenario
        showScene = true
    }

    /// 장면 한 줄. `mark` 는 함께 보는 장면 · AI 가 만든 장면의 표시 그림이다.
    private func sceneRow(title: String, note: Text, mark: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            LineRow(title: Text(title.bidiIsolated), subtitle: note) {
                if let mark {
                    Image(systemName: mark)
                        .scaledFont(size: 12, weight: .semibold)
                        .foregroundColor(Brand.nila)
                        .accessibilityHidden(true)
                }
                LineRowChevron()
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func addReplyButton(_ scenario: ConversationScenario) -> some View {
        Button { addReplyScenario = scenario } label: {
            Label(scenario.root.speaker == .me ? String(localized: "상대방 대답 추가하기") : String(localized: "내 대답 추가하기"),
                  systemImage: "plus.bubble")
        }
    }

    private var sharedRows: some View {
        ForEach(sharedScenarios) { shared in
            let scenario = shared.toScenario()
            sceneRow(title: scenario.title,
                     note: Text(verbatim: "\(scenario.titleKo.bidiIsolated) · ")
                        + (shared.ownedByMe ? Text("내가 공유") : Text("친구가 공유")),
                     mark: "person.2.fill") { open(scenario) }
                .contextMenu {
                    addReplyButton(scenario)
                    if shared.ownedByMe {
                        Button { shareScenario(id: shared.id) } label: {
                            Label("친구에게 공유하기", systemImage: "person.2.fill")
                        }
                        Button(role: .destructive) { stopSharedScenario(shared) } label: {
                            Label("공유 끊기", systemImage: "person.2.slash.fill")
                        }
                        Button(role: .destructive) { deleteSharedScenario(shared) } label: {
                            Label("이 스몰토크 삭제", systemImage: "trash")
                        }
                    }
                }
        }
    }

    private var myRows: some View {
        ForEach(unsharedUserScenarios) { userScenario in
            let scenario = userScenario.toScenario()
            sceneRow(title: scenario.title,
                     note: Text(verbatim: "\(scenario.titleKo.bidiIsolated) · ") + Text("내가 만든")) { open(scenario) }
                .contextMenu {
                    addReplyButton(scenario)
                    Button { shareUserScenario(userScenario) } label: {
                        Label("친구에게 공유하기", systemImage: "person.2.fill")
                    }
                    Button(role: .destructive) { userScenarioStore.delete(id: userScenario.id) } label: {
                        Label("이 스몰토크 삭제", systemImage: "trash")
                    }
                }
        }
    }

    private var aiRows: some View {
        ForEach(aiScenarios) { ai in
            sceneRow(title: ai.title,
                     note: Text(verbatim: "\(ai.titleKo.bidiIsolated) · ") + Text("\(ai.vocabulary.count) 단어"),
                     mark: "sparkles") {
                selectedAIScenario = ai
                showAIDetail = true
            }
            .contextMenu {
                Button(role: .destructive) { aiScenarioStore.delete(id: ai.id) } label: {
                    Label("삭제", systemImage: "trash")
                }
            }
        }
    }

    // MARK: 새 장면 (만드는 길 넷)

    private var makeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("새 장면")
                .scaledFont(size: 12, design: .monospaced)
                .foregroundColor(Brand.sub)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8),
                                     count: dynamicTypeSize.isAccessibilitySize ? 1 : 2),
                      spacing: 8) {
                if aiAllowed {
                    makeButton("AI로 생성하기") {
                        // AI 시나리오 만들기는 Pro (이미 만든 AI 시나리오는 그대로 보고 연습한다)
                        if pro.allows(.aiScenario) { showGenerateScenario = true } else { pro.showPaywall(.aiScenario) }
                    }
                }
                makeButton("직접 만들기") { showAddScenario = true }
                makeButton("대화 가져오기") { showConversationImport = true }
                makeButton("학습 노트 가져오기") { showNoteImport = true }
            }
        }
        .padding(.top, 20)
    }

    private func makeButton(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .scaledFont(size: 14, weight: .bold)
                .foregroundColor(Brand.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 52)
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Brand.ink, lineWidth: 1.5))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: 공유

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

    // 이미 SharedScenario로 올라간 것의 공유 해제
    private func stopSharedScenario(_ shared: SharedScenario) {
        Task {
            isStoppingShare = true
            defer { isStoppingShare = false }
            let ok = await sharedScenarioStore.stopSharing(id: shared.id)
            if !ok { shareError = sharedScenarioStore.lastError }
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
