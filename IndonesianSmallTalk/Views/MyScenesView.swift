import CloudKit
import SwiftUI

/// 내가 만든 장면. 새 장면 만들기(AI · 직접)와 내가 만든 · 함께 보는 · AI 로 만든 장면이 여기 모인다.
/// (전에는 홈에 섞여 있었고, 만들기는 떠 있는 + 단추였다)
struct MyScenesView: View {
    private let language = AppLanguage.learning
    @ObservedObject private var pro = MalmunPro.shared
    @EnvironmentObject var userScenarioStore: UserScenarioStore
    @EnvironmentObject var sharedScenarioStore: SharedScenarioStore
    @EnvironmentObject var sharedReplyStore: SharedReplyStore
    @EnvironmentObject var aiScenarioStore: AIScenarioStore
    @State private var selectedScenario: ConversationScenario?
    @State private var selectedAIScenario: AIScenario?
    @State private var showPractice = false
    @State private var showVoicePractice = false
    @State private var showAIDetail = false
    @State private var showAddScenario = false
    @State private var showGenerateScenario = false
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
            VStack(spacing: 0) {
                createCard
                    .padding(.horizontal, 18)
                    .padding(.top, 12)
                sharedSection
                myScenarioSection
                aiScenarioSection
                Color.clear.frame(height: 32)
            }
        }
        .background(Brand.paper)
        .navigationTitle("내가 만든 장면")
        .navigationBarTitleDisplayMode(.inline)
        .task { aiAllowed = await ChinaMainlandGate.allowsAIGeneration() }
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
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .refreshable {
            await sharedScenarioStore.refresh()
            await sharedReplyStore.refresh(forScenarios: sharedScenarioStore.allScenarios)
        }
    }

    // MARK: 새 장면 만들기

    private var createCard: some View {
        VStack(spacing: 0) {
            if aiAllowed {
                createRow(icon: "sparkles",
                          title: "AI로 생성하기",
                          subtitle: "주제를 입력하면 AI가 대화를 만들어줘요") {
                    // AI 시나리오 만들기는 Pro (이미 만든 AI 시나리오는 그대로 보고 연습한다)
                    if pro.allows(.aiScenario) { showGenerateScenario = true } else { pro.showPaywall(.aiScenario) }
                }
                Divider().overlay(Brand.chip).padding(.leading, 60)
            }
            createRow(icon: "square.and.pencil",
                      title: "직접 만들기",
                      subtitle: "대화 노드를 직접 입력해요") {
                showAddScenario = true
            }
        }
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Brand.card))
    }

    private func createRow(icon: String, title: LocalizedStringKey, subtitle: LocalizedStringKey,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Brand.orangeText)
                    .frame(width: 34, height: 34)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Brand.mine))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .scaledFont(size: 15, weight: .bold)
                        .foregroundColor(Brand.ink)
                        .multilineTextAlignment(.leading)
                    Text(subtitle)
                        .scaledFont(size: 12)
                        .foregroundColor(Brand.sub)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 8)
                Image(systemName: "plus")
                    .scaledFont(size: 13, weight: .bold)
                    .foregroundColor(Brand.sub)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: 목록

    private func sectionHeader(_ title: LocalizedStringKey, icon: String? = nil, loading: Bool = false) -> some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon)
                    .scaledFont(size: 12)
                    .foregroundColor(Brand.nila)
            }
            Text(title).accessibilityAddTraits(.isHeader)
                .scaledFont(size: 13, weight: .bold)
                .foregroundColor(Brand.sub)
            Spacer()
            if loading {
                ProgressView().scaleEffect(0.7)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 22)
    }

    @ViewBuilder
    private var sharedSection: some View {
        if !sharedScenarios.isEmpty || (sharedScenarioStore.lastError != nil && !Self.hidesSyncErrors) {
            sectionHeader("함께 보는 스몰토크", icon: "person.2.fill", loading: sharedScenarioStore.isLoading)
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
                Label(err, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundColor(Brand.bad)
                    .padding(.horizontal, 18)
                    .padding(.top, 4)
            }
        }
    }

    @ViewBuilder
    private var myScenarioSection: some View {
        if !unsharedUserScenarios.isEmpty {
            sectionHeader("내 스몰토크")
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

    @ViewBuilder
    private var aiScenarioSection: some View {
        if !aiScenarios.isEmpty {
            sectionHeader("AI 생성 시나리오", icon: "sparkles")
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
