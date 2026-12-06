import LeeoKit
import SwiftUI

struct PracticeView: View {
    @StateObject var session: PracticeSession
    @EnvironmentObject var userReplyStore: UserReplyStore
    @EnvironmentObject var sharedReplyStore: SharedReplyStore
    @EnvironmentObject var sharedScenarioStore: SharedScenarioStore
    @StateObject private var speech = SpeechManager()
    @Environment(\.dismiss) private var dismiss
    @State private var showCoachTip = false
    @State private var selectedForTip: ConversationNode?
    @State private var showResult = false
    @State private var animateChoice = false
    @State private var showTranslation: Set<String> = []
    @State private var showTreeView = false
    @State private var showVoicePractice = false
    /// 설정 ▸ 앞으로 만들 기능 ▸ 새 디자인 미리 써 보기. 꺼져 있으면 지금 짜임(`legacy…`)으로 그린다.
    @AppStorage(LeeoPreview.key("design.new")) private var newDesign = false
    @State private var autoSpeak = true
    @State private var lastSpokenId: String?
    @State private var openerChosen = false
    @State private var selectedPreOpener: ConversationNode? = nil
    @State private var addReplyTarget: AddReplyTarget? = nil
    @State private var replyToEdit: UserReply? = nil
    @State private var finishCountdown: Int = 10
    @State private var countdownTask: Task<Void, Never>? = nil

    private var currentParentId: String {
        session.currentPath.last?.id ?? ""
    }

    private var openerParentId: String {
        "openers-\(session.scenario.id.uuidString)"
    }

    private var preOpenerParentId: String {
        "pre-openers-\(session.scenario.id.uuidString)"
    }

    private var alternativeOpeners: [ConversationNode] {
        userReplyStore.replies(for: openerParentId).map { $0.toNode() }
    }

    private var allOpeners: [ConversationNode] {
        [session.scenario.root] + alternativeOpeners
    }

    private var preOpeners: [ConversationNode] {
        userReplyStore.replies(for: preOpenerParentId).map { $0.toNode() }
    }

    /// 현재 시나리오 root의 반대 발화자 (pre-opener는 항상 root와 반대)
    private var preOpenerSpeaker: ConversationNode.Speaker {
        session.scenario.root.speaker == .other ? .me : .other
    }

    private var preOpenerSectionLabel: String {
        preOpenerSpeaker == .me ? String(localized: "내가 먼저 말할 때") : String(localized: "상대방이 먼저 말할 때")
    }

    private var preOpenerAddLabel: String {
        preOpenerSpeaker == .me ? String(localized: "내가 먼저 말하는 대화 추가하기") : String(localized: "상대방이 먼저 말하는 대화 추가하기")
    }

    private var defaultOpenerSectionLabel: String {
        session.scenario.root.speaker == .other ? String(localized: "상대방이 먼저 말할 때") : String(localized: "내가 먼저 말할 때")
    }

    private var shouldShowOpenerPicker: Bool {
        !openerChosen && session.currentPath.count == 1 && !preOpeners.isEmpty
    }

    /// 현재 시나리오가 공유 시나리오면 그 SharedScenario 반환 (없으면 nil)
    private var matchingSharedScenario: SharedScenario? {
        sharedScenarioStore.allScenarios.first { $0.id == session.scenario.id }
    }

    private var mergedChoices: [ConversationNode] {
        let local = userReplyStore.replies(for: currentParentId).map { $0.toNode() }
        let shared = sharedReplyStore.replies(for: currentParentId).map { $0.toNode() }
        let rootId = session.scenario.root.id

        // pre-opener 선택 직후: 원래 첫 마디들(allOpeners)이 응답 선택지로 노출
        if selectedPreOpener != nil && session.currentPath.count == 1 {
            return allOpeners + local + shared
        }
        // depth-1 + alternative opener selected: root-level replies still apply
        if session.currentPath.count == 1 && currentParentId != rootId {
            let rootLocal = userReplyStore.replies(for: rootId).map { $0.toNode() }
            let rootShared = sharedReplyStore.replies(for: rootId).map { $0.toNode() }
            return session.availableChoices + local + rootLocal + shared + rootShared
        }
        return session.availableChoices + local + shared
    }

    /// opener picker 가 보일 때 root.id 에 등록된 응답 — 오프너 선택 전에도 바로 보여줌
    private var rootLevelReplies: [ConversationNode] {
        let rootId = session.scenario.root.id
        let local = userReplyStore.replies(for: rootId).map { $0.toNode() }
        let shared = sharedReplyStore.replies(for: rootId).map { $0.toNode() }
        return local + shared
    }

    /// 루트에 있거나 선택지가 있거나 상대방이 방금 말했으면 선택지 영역 노출
    private var shouldShowChoices: Bool {
        !mergedChoices.isEmpty
            || session.currentPath.last?.speaker == .other
            || session.currentPath.count == 1
    }

    /// 루트가 아닌 상태에서 내 차례인데 선택지가 없으면 종료
    private var shouldShowFinish: Bool {
        mergedChoices.isEmpty
            && session.currentPath.last?.speaker == .me
            && session.currentPath.count > 1
    }

    /// 다음에 추가할 응답의 발화자 (현재 마지막 발화자의 반대)
    private var nextSpeaker: ConversationNode.Speaker {
        session.currentPath.last?.speaker == .me ? .other : .me
    }

    var body: some View {
        ZStack {
            Brand.paper.ignoresSafeArea()

            VStack(spacing: 0) {
                // ── 상단 헤더
                if newDesign { topBar } else { legacyTopBar }

                // ── 진행도 바
                if newDesign { progressSection } else { legacyProgressSection }

                // ── 대화 히스토리 + 선택지
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 0) {
                            if shouldShowOpenerPicker {
                                // 첫 마디 선택 화면
                                openerPickerSection
                                    .id("openers")

                                // 오프너 선택 전에도 추가된 응답을 바로 볼 수 있게
                                if !rootLevelReplies.isEmpty {
                                    rootReplyPreviewSection
                                        .id("root-replies")
                                }
                            } else {
                                // 대화 히스토리
                                ForEach(Array(session.currentPath.enumerated()), id: \.element.id) { idx, node in
                                    chatBubbleView(idx: idx, node: node)
                                        .transition(.motion(.asymmetric(
                                            insertion: .move(edge: .bottom).combined(with: .opacity),
                                            removal: .move(edge: .trailing).combined(with: .opacity)
                                        )))
                                }

                                // 선택지
                                if shouldShowChoices {
                                    choiceSection
                                        .id("choices")
                                }

                                // 완료 버튼
                                if shouldShowFinish {
                                    finishButton
                                }
                            }

                            Spacer(minLength: 100)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                    }
                    .onChange(of: session.currentPath.count) {
                        withAnimation(.spring()) {
                            proxy.scrollTo("choices", anchor: .center)
                        }
                        if autoSpeak, let last = session.currentPath.last {
                            speakNode(last)
                        }
                    }
                    .onAppear {
                        guard !shouldShowOpenerPicker else { return }
                        if autoSpeak, let last = session.currentPath.last {
                            speakNode(last)
                        }
                    }
                    .onChange(of: session.isFinished) { _, finished in
                        if finished {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                proxy.scrollTo("finish", anchor: .bottom)
                            }
                        }
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if newDesign && !shouldShowFinish { bottomBar }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $showVoicePractice) {
            VoicePracticeView(session: PracticeSession(scenario: session.scenario))
        }
        .sheet(isPresented: $showTreeView) {
            TreeSheetView(scenario: session.scenario)
        }
        .sheet(item: $selectedForTip) { node in
            CoachTipView(node: node)
        }
        .sheet(item: $addReplyTarget) { target in
            AddUserReplyView(
                parentNodeId: target.parentNodeId,
                nextSpeaker: target.speaker,
                sharedScenario: target.sharedScenario
            )
        }
        .sheet(item: $replyToEdit) { reply in
            AddUserReplyView(
                parentNodeId: reply.parentNodeId,
                nextSpeaker: reply.speakerRaw == "other" ? .other : .me,
                sharedScenario: nil,
                editingReply: reply
            )
        }
        .navigationDestination(isPresented: $showResult) {
            ResultView(session: session, onRestart: {
                session.reset()
                openerChosen = false
                selectedPreOpener = nil
                showResult = false
            })
        }
        .onChange(of: shouldShowFinish) { _, isShowing in
            if isShowing { startFinishCountdown() }
            else { cancelFinishCountdown() }
        }
    }

    // MARK: Top Bar

    /// 뒤로 · "장면 이름 · 2/6" · 별 점수. 갈래 보기와 자동 읽기는 아래 ⋯ 로 옮겼다.
    private var topBar: some View {
        HStack(spacing: 8) {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.backward")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Brand.ink)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text("뒤로"))

            Text(verbatim: "\(session.scenario.titleKo.bidiIsolated) · \(turnsDone)/\(turnsTotal)")
                .scaledFont(size: 16, weight: .bold)
                .foregroundColor(Brand.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)

            // 점수 (내가 말해서 얻은 것이라 주황)
            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .scaledFont(size: 11)
                Text("\(session.score)")
                    .scaledFont(size: 14, weight: .bold)
            }
            .foregroundColor(Brand.orangeText)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("점수"))
            .accessibilityValue(Text(verbatim: "\(session.score)"))
        }
        .padding(.leading, 4)
        .padding(.trailing, 12)
        .padding(.vertical, 2)
        .background(Brand.card)
    }

    /// 주고받은 횟수 / 가장 긴 갈래의 횟수 (진행 막대와 같은 값)
    private var turnsDone: Int { session.currentPath.count - 1 }
    private var turnsTotal: Int { max(turnsDone, session.scenario.root.longestPath - 1) }

    // MARK: Progress
    private var progressSection: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Brand.chip).frame(height: 5)
                Capsule()
                    .fill(Brand.orange)
                    .frame(width: geo.size.width * min(1, session.progressRatio), height: 5)
                    .animation(.spring(response: 0.4), value: session.progressRatio)
            }
        }
        .frame(height: 5)
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
        .background(Brand.card)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("진행도"))
        .accessibilityValue(Text(verbatim: "\(turnsDone)/\(turnsTotal)"))
    }

    // MARK: Bottom Bar

    /// ⋯ (갈래 보기 · 자동 읽기) 와 주요 단추 "소리 내어 말하기" (같은 장면의 음성 연습을 연다)
    private var bottomBar: some View {
        HStack(spacing: 10) {
            Menu {
                Button { showTreeView = true } label: {
                    Label("대화 트리 보기", systemImage: "arrow.triangle.branch")
                }
                Button {
                    autoSpeak.toggle()
                    if !autoSpeak { speech.stopSpeaking() }
                } label: {
                    autoSpeak ? Label("자동 읽기 끄기", systemImage: "speaker.slash")
                              : Label("자동 읽기 켜기", systemImage: "speaker.wave.2")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Brand.ink)
                    .frame(width: 50, height: 50)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Brand.chip))
            }
            .accessibilityLabel(Text("더 보기"))

            Button {
                speech.stopSpeaking()
                showVoicePractice = true
            } label: {
                Label("소리 내어 말하기", systemImage: "mic.fill")
            }
            .buttonStyle(MalmunPrimaryButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(Brand.paper)
    }

    // MARK: 지금 화면 (새 디자인을 켜지 않았을 때)
    // 새 디자인을 모두에게 내는 배포에서 이 묶음과 LegacyPracticeViews.swift 를 지운다.

    /// 말풍선: 새 디자인은 눌러서 펼치는 말풍선, 지금 화면은 발음 · 듣기 단추가 늘 보이는 말풍선.
    @ViewBuilder
    private func chatBubble(node: ConversationNode, isLatest: Bool, expanded: Bool, isSpeakingThis: Bool,
                            onToggleTranslation: @escaping () -> Void, onSpeak: @escaping () -> Void,
                            onTip: (() -> Void)?) -> some View {
        if newDesign {
            ChatBubbleView(node: node, isLatest: isLatest, expanded: expanded, isSpeakingThis: isSpeakingThis,
                           onToggleTranslation: onToggleTranslation, onSpeak: onSpeak, onTip: onTip)
        } else {
            LegacyChatBubbleView(node: node, isLatest: isLatest, showTranslation: expanded, isSpeakingThis: isSpeakingThis,
                                 onToggleTranslation: onToggleTranslation, onSpeak: onSpeak)
        }
    }

    @ViewBuilder
    private func choiceButton(node: ConversationNode, index: Int,
                              onTap: @escaping () -> Void, onTipTap: @escaping () -> Void) -> some View {
        if newDesign {
            ChoiceButton(node: node, index: index, isMine: node.speaker == .me, onTap: onTap, onTipTap: onTipTap)
        } else {
            LegacyChoiceButton(node: node, index: index, onTap: onTap, onTipTap: onTipTap)
        }
    }

    private var legacyTopBar: some View {
        HStack(spacing: 12) {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.backward")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Brand.ink)
                    .frame(width: 36, height: 36)
                    .background(Brand.card)
                    .clipShape(Circle())
            }
            .accessibilityLabel(Text("뒤로"))

            VStack(alignment: .leading, spacing: 1) {
                Text(session.scenario.title.bidiIsolated)
                    .scaledFont(size: 16, weight: .bold)
                Text(verbatim: "\(session.scenario.titleKo.bidiIsolated) · \(session.scenario.difficulty.labelKo)")
                    .scaledFont(size: 11)
                    .foregroundColor(Brand.sub)
            }

            Spacer()

            // 트리 보기 버튼
            Button(action: { showTreeView = true }) {
                Image(systemName: "arrow.triangle.branch")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Brand.sub)
                    .frame(width: 32, height: 32)
                    .background(Brand.chip)
                    .clipShape(Circle())
            }
            .accessibilityLabel(Text("대화 트리 보기"))

            // 자동읽기 토글
            Button(action: {
                autoSpeak.toggle()
                if !autoSpeak { speech.stopSpeaking() }
            }) {
                Image(systemName: autoSpeak ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(autoSpeak ? Brand.nila : Brand.sub)
                    .frame(width: 32, height: 32)
                    .background(autoSpeak ? Brand.nila.opacity(0.12) : Brand.chip)
                    .clipShape(Circle())
            }
            .accessibilityLabel(autoSpeak ? Text("자동 읽기 끄기") : Text("자동 읽기 켜기"))

            // 점수
            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .scaledFont(size: 11)
                Text("\(session.score)")
                    .scaledFont(size: 14, weight: .bold)
            }
            .foregroundColor(Brand.orangeText)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Brand.mine)
            .cornerRadius(20)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("점수"))
            .accessibilityValue(Text(verbatim: "\(session.score)"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Brand.card)
        .shadow(color: .black.opacity(0.04), radius: 4, y: 2)
    }

    private var legacyProgressSection: some View {
        VStack(spacing: 4) {
            HStack {
                Text("진행도")
                    .scaledFont(size: 11)
                    .foregroundColor(Brand.sub)
                Spacer()
                Text("\(session.currentPath.count - 1)턴")
                    .scaledFont(size: 11, weight: .semibold)
                    .foregroundColor(Brand.sub)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Brand.chip).frame(height: 5)
                    Capsule()
                        .fill(Brand.orange)
                        .frame(width: geo.size.width * session.progressRatio, height: 5)
                        .animation(.spring(response: 0.4), value: session.progressRatio)
                }
            }
            .frame(height: 5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Brand.card)
    }

    // MARK: Choices
    private var choiceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                (nextSpeaker == .me ? Text("어떻게 대답할까요?") : Text("상대방이 뭐라고 할까요?"))
                    .scaledFont(size: 14, weight: .bold)
                    .foregroundColor(nextSpeaker == .me ? Brand.orangeText : Brand.nila)
                Spacer()
                // 작은 + 아이콘 — 눌러서 직접 추가도 가능
                Button {
                    addReplyTarget = AddReplyTarget(
                        parentNodeId: currentParentId,
                        speaker: nextSpeaker,
                        sharedScenario: matchingSharedScenario
                    )
                } label: {
                    Image(systemName: "plus.circle")
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("직접 추가하기"))
            }
            .padding(.top, 8)

            ForEach(Array(mergedChoices.enumerated()), id: \.element.id) { idx, choice in
                choiceButton(
                    node: choice,
                    index: idx,
                    onTap: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            session.choose(choice)
                        }
                        if selectedPreOpener != nil { selectedPreOpener = nil }
                    },
                    onTipTap: { selectedForTip = choice }
                )
                .contextMenu {
                    if choice.coachTip != nil {
                        Button { selectedForTip = choice } label: {
                            Label("코치 팁", systemImage: "lightbulb")
                        }
                    }
                    // 같은 위치에 추가
                    Button {
                        addReplyTarget = AddReplyTarget(
                            parentNodeId: currentParentId,
                            speaker: choice.speaker,
                            sharedScenario: matchingSharedScenario
                        )
                    } label: {
                        Label("같은 위치에 추가하기", systemImage: "plus.circle")
                    }

                    if choice.isUserAdded, let rid = choice.userReplyId {
                        // 수정
                        if let reply = userReplyStore.replies.first(where: { $0.id == rid }) {
                            Button { replyToEdit = reply } label: {
                                Label("수정하기", systemImage: "pencil")
                            }
                        }
                        // 삭제
                        Button(role: .destructive) {
                            if let sharedScenario = matchingSharedScenario,
                               sharedReplyStore.replies.contains(where: { $0.id == rid }) {
                                Task { await sharedReplyStore.delete(id: rid, parentScenario: sharedScenario) }
                            } else {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    userReplyStore.delete(id: rid)
                                }
                            }
                        } label: {
                            choice.speaker == .me ? Label("내 대답 삭제", systemImage: "trash") : Label("상대방 응답 삭제", systemImage: "trash")
                        }
                    }
                }
                .transition(.motion(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .opacity
                )))
            }
            .animation(.spring(response: 0.38, dampingFraction: 0.82), value: mergedChoices.count)

            // 선택지가 없을 때만 빈 상태 힌트
            if mergedChoices.isEmpty {
                Text("길게 눌러서 추가하거나 위 + 버튼을 이용하세요")
                    .scaledFont(size: 12)
                    .foregroundColor(Brand.sub)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 12)
            }
        }
        .id("choices")
    }

    // MARK: Chat Bubble Helper

    @ViewBuilder
    private func chatBubbleView(idx: Int, node: ConversationNode) -> some View {
        let bubble = chatBubble(
            node: node,
            isLatest: idx == session.currentPath.count - 1,
            expanded: showTranslation.contains(node.id),
            isSpeakingThis: speech.isSpeaking && lastSpokenId == node.id,
            onToggleTranslation: {
                if showTranslation.contains(node.id) {
                    showTranslation.remove(node.id)
                } else {
                    showTranslation.insert(node.id)
                }
            },
            onSpeak: { speakNode(node) },
            onTip: node.coachTip == nil ? nil : { selectedForTip = node }
        )
        .id(node.id)

        bubble.contextMenu {
            // 같은 위치에 추가 (형제 노드)
            if idx == 0 {
                Button {
                    addReplyTarget = AddReplyTarget(
                        parentNodeId: openerParentId,
                        speaker: session.scenario.root.speaker,
                        sharedScenario: nil
                    )
                } label: {
                    Label("다른 첫 마디 추가하기", systemImage: "plus.bubble")
                }
                Button {
                    addReplyTarget = AddReplyTarget(
                        parentNodeId: preOpenerParentId,
                        speaker: preOpenerSpeaker,
                        sharedScenario: nil
                    )
                } label: {
                    Label(preOpenerAddLabel, systemImage: "text.bubble")
                }
            } else {
                let parentNode = session.currentPath[idx - 1]
                Button {
                    addReplyTarget = AddReplyTarget(
                        parentNodeId: parentNode.id,
                        speaker: node.speaker,
                        sharedScenario: matchingSharedScenario
                    )
                } label: {
                    Label("이 위치에 대화 추가하기", systemImage: "plus.bubble")
                }
            }

            // 수정 / 삭제 (사용자 추가 노드만)
            if node.isUserAdded {
                if let rid = node.userReplyId {
                    if let reply = userReplyStore.replies.first(where: { $0.id == rid }) {
                        Button { replyToEdit = reply } label: {
                            Label("수정하기", systemImage: "pencil")
                        }
                    }
                    Button(role: .destructive) {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            userReplyStore.delete(id: rid)
                            if idx == 0 {
                                session.currentPath = [session.scenario.root]
                                openerChosen = false
                                selectedPreOpener = nil
                            } else {
                                session.currentPath = Array(session.currentPath.prefix(idx))
                            }
                        }
                    } label: {
                        Label("삭제하기", systemImage: "trash")
                    }
                }
            }
        }
    }

    // MARK: Opener Picker

    private var openerPickerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("어떻게 시작할까요?")
                    .scaledFont(size: 13, weight: .semibold)
                    .foregroundColor(Brand.sub)
                Spacer()
            }
            .padding(.top, 16)

            // ── pre-opener (root와 반대 발화자 먼저) ────────────
            if !preOpeners.isEmpty {
                sectionLabel(preOpenerSectionLabel, color: tint(for: preOpenerSpeaker))

                ForEach(Array(preOpeners.enumerated()), id: \.element.id) { idx, opener in
                    preOpenerItem(opener: opener, idx: idx)
                        .transition(.motion(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .move(edge: .trailing).combined(with: .opacity)
                        )))
                }
                .animation(.spring(response: 0.38, dampingFraction: 0.82), value: preOpeners.count)
            }

            addButton(label: preOpenerAddLabel, icon: "text.bubble.fill", color: tint(for: preOpenerSpeaker)) {
                addReplyTarget = AddReplyTarget(parentNodeId: preOpenerParentId,
                                               speaker: preOpenerSpeaker,
                                               sharedScenario: nil)
            }

            // ── 기본 opener: 루트는 항상 하나 ──────────────────
            sectionLabel(defaultOpenerSectionLabel, color: tint(for: session.scenario.root.speaker))
                .padding(.top, 8)

            openerCard(opener: session.scenario.root, index: 0)
                .onTapGesture { chooseRootOpener() }
                .accessibleTap(hint: "첫 마디 선택 후 바로 연습") { chooseRootOpener() }
        }
    }

    private func tint(for speaker: ConversationNode.Speaker) -> Color {
        speaker == .me ? Brand.orangeText : Brand.nila
    }

    private func chooseRootOpener() {
        openerChosen = true
        if autoSpeak { speakNode(session.scenario.root) }
    }

    private func choosePreOpener(_ opener: ConversationNode) {
        selectedPreOpener = opener
        session.setPreOpener(opener)
        openerChosen = true
        if autoSpeak { speakNode(opener) }
    }

    @ViewBuilder
    private func sectionLabel(_ text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 3, height: 13)
            Text(text)
                .scaledFont(size: 11, weight: .semibold)
                .foregroundColor(color)
        }
        .padding(.top, 4)
    }

    // Button 없이 순수 뷰만 반환 — contextMenu와 onTapGesture를 호출부에서 분리 적용
    private func openerCard(opener: ConversationNode, index: Int) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Brand.chip)
                    .frame(width: 28, height: 28)
                Text("\(index + 1)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Brand.ink)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(opener.text.bidiIsolated)
                        .scaledFont(size: 14, weight: .medium)
                        .foregroundColor(Brand.ink)
                        .multilineTextAlignment(.leading)
                    if opener.isUserAdded {
                        Text("내가 추가")
                            .scaledFont(size: 9, weight: .bold)
                            .foregroundColor(Brand.orangeText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Brand.mine))
                    }
                }
                if !opener.displayRomanization.isEmpty {
                    Text(opener.displayRomanization.bidiIsolated)
                        .scaledFont(size: 10.5, design: .serif)
                        .italic()
                        .foregroundColor(Brand.sub)
                }
                Text(opener.meaning.bidiIsolated)
                    .scaledFont(size: 11)
                    .foregroundColor(Brand.sub)
            }
            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Brand.card)
        )
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    private func preOpenerItem(opener: ConversationNode, idx: Int) -> some View {
        openerCard(opener: opener, index: idx)
            .onTapGesture { choosePreOpener(opener) }
            .accessibleTap(hint: "첫 마디 선택 후 바로 연습") { choosePreOpener(opener) }
            .contextMenu {
                Button {
                    addReplyTarget = AddReplyTarget(parentNodeId: preOpenerParentId,
                                                    speaker: preOpenerSpeaker,
                                                    sharedScenario: nil)
                } label: { Label("추가하기", systemImage: "plus.circle") }
                Button {
                    if let rid = opener.userReplyId,
                       let reply = userReplyStore.replies.first(where: { $0.id == rid }) {
                        replyToEdit = reply
                    }
                } label: { Label("수정하기", systemImage: "pencil") }
                Button(role: .destructive) {
                    if let rid = opener.userReplyId {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            userReplyStore.delete(id: rid)
                        }
                    }
                } label: { Label("삭제하기", systemImage: "trash") }
            }
    }

    @ViewBuilder
    private func addButton(label: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .scaledFont(size: 18)
                Text(label)
                    .scaledFont(size: 13, weight: .medium)
                Spacer()
            }
            .foregroundColor(color)
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(color.opacity(0.4), style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
                    .background(RoundedRectangle(cornerRadius: 14).fill(color.opacity(0.04)))
            )
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }

    // MARK: Root Reply Preview (opener picker 아래에 표시)

    private var rootReplyPreviewSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                (nextSpeaker == .me ? Text("추가된 내 대답") : Text("추가된 상대방 응답"))
                    .scaledFont(size: 13, weight: .semibold)
                    .foregroundColor(Brand.sub)
                Spacer()
                Text("첫 마디 선택 후 바로 연습")
                    .scaledFont(size: 11)
                    .foregroundColor(Brand.sub)
            }
            .padding(.top, 16)

            ForEach(Array(rootLevelReplies.enumerated()), id: \.element.id) { idx, choice in
                choiceButton(
                    node: choice,
                    index: idx,
                    onTap: {
                        // root opener 자동 선택 후 응답 진행
                        openerChosen = true
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            session.choose(choice)
                        }
                    },
                    onTipTap: { selectedForTip = choice }
                )
                .contextMenu {
                    if choice.coachTip != nil {
                        Button { selectedForTip = choice } label: {
                            Label("코치 팁", systemImage: "lightbulb")
                        }
                    }
                    Button {
                        addReplyTarget = AddReplyTarget(
                            parentNodeId: session.scenario.root.id,
                            speaker: choice.speaker,
                            sharedScenario: matchingSharedScenario
                        )
                    } label: { Label("같은 위치에 추가하기", systemImage: "plus.circle") }

                    if choice.isUserAdded {
                        if let rid = choice.userReplyId {
                            if let reply = userReplyStore.replies.first(where: { $0.id == rid }) {
                                Button { replyToEdit = reply } label: {
                                    Label("수정하기", systemImage: "pencil")
                                }
                            }
                            Button(role: .destructive) {
                                if let sharedScenario = matchingSharedScenario,
                                   sharedReplyStore.replies.contains(where: { $0.id == rid }) {
                                    Task { await sharedReplyStore.delete(id: rid, parentScenario: sharedScenario) }
                                } else {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                        userReplyStore.delete(id: rid)
                                    }
                                }
                            } label: {
                                choice.speaker == .me ? Label("내 대답 삭제", systemImage: "trash") : Label("상대방 응답 삭제", systemImage: "trash")
                            }
                        }
                    }
                }
                .transition(.motion(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                )))
            }
            .animation(.spring(response: 0.38, dampingFraction: 0.82), value: rootLevelReplies.count)
        }
    }

    // MARK: TTS

    private func speakNode(_ node: ConversationNode) {
        speech.stopSpeaking()
        lastSpokenId = node.id
        // 비교용 정규화로 이모지/특수기호를 거른 후 읽어줌
        let cleaned = SpeechManager.normalizeForMatch(node.text)
        let textToSpeak = cleaned.isEmpty ? node.text : cleaned
        speech.speak(textToSpeak, language: session.scenario.language)
    }

    // MARK: Finish / Extend

    private var finishButton: some View {
        VStack(spacing: 22) {
            // ── 완료 표시
            VStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 38))
                    .foregroundColor(Brand.good)
                Text("대화 완료!")
                    .scaledFont(size: 17, weight: .bold)
            }

            // ── 카운트다운 + 결과 이동
            VStack(spacing: 12) {
                ZStack {
                    // 배경 링
                    Circle()
                        .stroke(Brand.chip, lineWidth: 4)
                        .frame(width: 60, height: 60)
                    // 진행 링 (5 → 0)
                    Circle()
                        .trim(from: 0, to: CGFloat(finishCountdown) / 10.0)
                        .stroke(
                            Brand.nila,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: 60, height: 60)
                        .rotationEffect(.degrees(-90))
                        // 아랍어 화면에서도 12시에서 시작해 시계 방향으로 줄어들게
                        .environment(\.layoutDirection, .leftToRight)
                        .animation(.linear(duration: 1), value: finishCountdown)
                    // 숫자
                    Text("\(finishCountdown)")
                        .scaledFont(size: 20, weight: .bold, design: .rounded)
                        .foregroundColor(Brand.nila)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.default, value: finishCountdown)
                }
                // 숫자만으로는 뜻이 안 들리므로 VoiceOver 에는 문장으로 읽어 준다
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(finishCountdown)초 후 결과 화면으로 이동"))

                Button {
                    cancelFinishCountdown()
                    showResult = true
                } label: {
                    Text("결과 화면으로 가기")
                }
                .buttonStyle(MalmunPrimaryButtonStyle())
            }

            // ── 다음 뎁스 추가
            VStack(spacing: 6) {
                Text("또는 대화를 이어갈 수 있어요")
                    .scaledFont(size: 11)
                    .foregroundColor(Brand.sub)

                Button {
                    cancelFinishCountdown()
                    addReplyTarget = AddReplyTarget(
                        parentNodeId: currentParentId,
                        speaker: nextSpeaker,
                        sharedScenario: matchingSharedScenario
                    )
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: nextSpeaker == .other
                              ? "bubble.right.fill" : "bubble.left.fill")
                            .scaledFont(size: 13)
                        (nextSpeaker == .other
                             ? Text("상대방 다음 대화 추가")
                             : Text("내 다음 대화 추가"))
                            .scaledFont(size: 13, weight: .semibold)
                    }
                    .foregroundColor(tint(for: nextSpeaker))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(tint(for: nextSpeaker).opacity(0.5), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .id("finish")
    }

    // MARK: Countdown

    private func startFinishCountdown() {
        finishCountdown = 10
        countdownTask?.cancel()
        countdownTask = Task {
            do {
                var remaining = 10
                while remaining > 0 {
                    try await Task.sleep(nanoseconds: 1_000_000_000)
                    remaining -= 1
                    await MainActor.run {
                        withAnimation { finishCountdown = remaining }
                    }
                }
                await MainActor.run { showResult = true }
            } catch {
                // 취소됨 — 아무것도 하지 않음
            }
        }
    }

    private func cancelFinishCountdown() {
        countdownTask?.cancel()
        countdownTask = nil
        finishCountdown = 10
    }
}

// MARK: - Chat Bubble View

/// 말풍선. 상대의 말은 카드색 + 쪽빛 왼쪽 줄, 내 말은 옅은 주황 바탕.
/// 기본은 문장만 보이고, 누르면 뜻 · 발음 · 긍정/부정 · 듣기 · 코치 팁이 펼쳐진다.
struct ChatBubbleView: View {
    let node: ConversationNode
    let isLatest: Bool
    let expanded: Bool
    var isSpeakingThis: Bool = false
    let onToggleTranslation: () -> Void
    var onSpeak: (() -> Void)? = nil
    var onTip: (() -> Void)? = nil

    private var isMe: Bool { node.speaker == .me }
    private var tint: Color { isMe ? Brand.orangeText : Brand.nila }
    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if isMe { Spacer(minLength: 40) }

            VStack(alignment: isMe ? .trailing : .leading, spacing: 3) {
                bubble
                // 줄 수를 줄이려고 안내는 가장 최근 말에만 붙인다
                if isLatest && !expanded {
                    Text("탭하면 뜻 보기")
                        .scaledFont(size: 11)
                        .foregroundColor(Brand.sub)
                        .accessibilityHidden(true)
                }
            }

            if !isMe { Spacer(minLength: 40) }
        }
        .padding(.vertical, 4)
    }

    private var bubble: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                (isMe ? Text("나") : Text("상대"))
                    .scaledFont(size: 11, weight: .bold)
                if isSpeakingThis {
                    Image(systemName: "speaker.wave.2.fill")
                        .scaledFont(size: 10)
                        .symbolEffect(.bounce, value: isSpeakingThis)
                }
            }
            .foregroundColor(tint)

            // 배우는 언어 (메인)
            Text(node.text.bidiIsolated)
                .scaledFont(size: 15, weight: isLatest ? .semibold : .regular)
                .foregroundColor(Brand.ink)
                .multilineTextAlignment(.leading)

            if expanded {
                Text(node.meaning.bidiIsolated)
                    .scaledFont(size: 13)
                    .foregroundColor(Brand.sub)
                    .multilineTextAlignment(.leading)

                if !node.displayRomanization.isEmpty {
                    Text(node.displayRomanization.bidiIsolated)
                        .scaledFont(size: 12, design: .serif)
                        .foregroundColor(Brand.sub)
                        .multilineTextAlignment(.leading)
                }

                details
            }
        }
        .padding(.leading, isMe ? 14 : 16)
        .padding(.trailing, 14)
        .padding(.vertical, 10)
        .background(isMe ? Brand.mine : Brand.card)
        // 상대의 말: 쪽빛 왼쪽 줄 (글자 방향을 따라 앞쪽에 선다)
        .overlay(alignment: .leading) {
            if !isMe { Brand.nila.frame(width: 3) }
        }
        .clipShape(shape)
        .contentShape(shape)
        .onTapGesture {
            withAnimation(.spring(response: 0.3)) { onToggleTranslation() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(node.speaker.labelKo), \(node.text)"))
        .accessibilityValue(Text(verbatim: expanded ? node.meaning : ""))
        .accessibleTap(hint: expanded ? "뜻 숨기기" : "탭하면 뜻 보기") {
            withAnimation(.spring(response: 0.3)) { onToggleTranslation() }
        }
        // 펼친 칸의 단추들은 VoiceOver 에서 동작으로 바로 쓴다
        .accessibilityActions {
            if let onSpeak { Button("듣기", action: onSpeak) }
            if let onTip { Button("코치 팁", action: onTip) }
        }
    }

    /// 펼쳤을 때만: 긍정/부정 · 코치 팁 · 듣기
    private var details: some View {
        HStack(spacing: 6) {
            if node.polarity != .neutral {
                (node.polarity == .positive ? Text("긍정 +") : Text("부정 −"))
                    .scaledFont(size: 11, weight: .bold)
                    .foregroundColor(Brand.sub)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Brand.chip))
            }
            Spacer(minLength: 8)
            if let onTip {
                Button(action: onTip) {
                    Image(systemName: "lightbulb")
                        .scaledFont(size: 15, weight: .medium)
                        .frame(width: 44, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("코치 팁"))
            }
            if let onSpeak {
                Button(action: onSpeak) {
                    Image(systemName: "speaker.wave.2")
                        .scaledFont(size: 15, weight: .medium)
                        .frame(width: 44, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("듣기"))
            }
        }
        .foregroundColor(tint)
        .padding(.top, 2)
    }
}

// MARK: - Choice Button

/// 고르는 칸: 번호 · 문장 · 뜻. 누르는 동안 내 답이면 주황 테 + 옅은 주황 바탕, 상대의 답이면 쪽빛 테.
/// (코치 팁은 길게 눌러서, 또는 고른 뒤 말풍선을 눌러서 본다)
struct ChoiceButton: View {
    let node: ConversationNode
    let index: Int
    var isMine: Bool = true
    let onTap: () -> Void
    let onTipTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                // 번호
                Text("\(index + 1)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Brand.ink)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Brand.chip))

                VStack(alignment: .leading, spacing: 4) {
                    Text(node.text.bidiIsolated)
                        .scaledFont(size: 15, weight: .semibold)
                        .foregroundColor(Brand.ink)
                        .multilineTextAlignment(.leading)
                    // 로마자로 쓰지 않는 언어는 읽는 법이 있어야 고를 수 있다
                    if !AppLanguage.learning.usesLatinScript, !node.displayRomanization.isEmpty {
                        Text(node.displayRomanization.bidiIsolated)
                            .scaledFont(size: 12, design: .serif)
                            .foregroundColor(Brand.sub)
                            .multilineTextAlignment(.leading)
                    }
                    Text(node.meaning.bidiIsolated)
                        .scaledFont(size: 13)
                        .foregroundColor(Brand.sub)
                        .multilineTextAlignment(.leading)
                    if node.isUserAdded {
                        Text("내가 추가")
                            .scaledFont(size: 10, weight: .bold)
                            .foregroundColor(Brand.orangeText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Brand.mine))
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        }
        .buttonStyle(ChoiceButtonStyle(isMine: isMine))
        // 코치 팁은 화면에서는 길게 눌러서, VoiceOver 에서는 동작으로 연다
        .accessibilityActions {
            if node.coachTip != nil {
                Button("코치 팁", action: onTipTap)
            }
        }
    }
}

private struct ChoiceButtonStyle: ButtonStyle {
    let isMine: Bool

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return configuration.label
            .background(shape.fill(configuration.isPressed ? (isMine ? Brand.mine : Brand.chip) : Brand.card))
            .overlay(shape.strokeBorder(configuration.isPressed ? (isMine ? Brand.orange : Brand.nila) : Color.clear, lineWidth: 1.5))
            .contentShape(shape)
    }
}

// MARK: - Pressable Style
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Add Reply Target
struct AddReplyTarget: Identifiable {
    let id = UUID()
    let parentNodeId: String
    let speaker: ConversationNode.Speaker
    let sharedScenario: SharedScenario?
}
