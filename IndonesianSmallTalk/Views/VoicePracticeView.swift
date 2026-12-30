import LeeoKit
import SwiftUI

struct VoicePracticeView: View {
    @StateObject var session: PracticeSession
    @EnvironmentObject private var userReplyStore: UserReplyStore
    @EnvironmentObject private var sharedReplyStore: SharedReplyStore
    @StateObject private var speech = SpeechManager()
    @Environment(\.dismiss) private var dismiss

    @State private var phase: Phase = .partnerSpeaking
    /// 말한 것이 어느 대답과도 맞지 않은 횟수 — 바뀔 때마다 아래 조작부를 살짝 흔든다
    @State private var matchFailures = 0
    @State private var matchedChoice: ConversationNode?
    @State private var showResult = false
    @State private var previewChoiceId: String?
    /// 내가 먼저 여는 대화의 첫 줄을 아직 말하지 않았다
    @State private var awaitingOpener = false
    @State private var showAddReply = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Phase {
        case partnerSpeaking   // 상대방 TTS 재생 중
        case waitingToRecord   // 녹음 대기
        case recording         // 녹음 중
        case processing        // 매칭 중
        case matched           // 매칭 완료, 다음 턴으로 전환
        case finished          // 대화 완료
        case needsReply        // 첫 줄뿐인 장면 — 이어질 대답을 먼저 더해야 한다
    }

    /// 지금 줄 다음에 올 수 있는 줄. 글자 연습처럼 내가 더한 대답 · 함께 보는 대답도 넣는다
    /// (내가 만든 스몰토크는 첫 줄만 장면에 있고 나머지는 모두 이렇게 더한 줄이다).
    private var choices: [ConversationNode] {
        let parent = session.currentNode?.id ?? ""
        return session.availableChoices
            + userReplyStore.replies(for: parent).map { $0.toNode() }
            + sharedReplyStore.replies(for: parent).map { $0.toNode() }
    }

    /// 지금 내가 말할 수 있는 줄
    private var targets: [ConversationNode] {
        awaitingOpener ? [session.scenario.root] : choices
    }

    var body: some View {
        // 결과는 밀어 넣지 않고 이 화면 안에서 바꿔 보여 준다. 밀어 넣은 화면 위에 또 밀어 넣으면
        // iOS 17 에서 결과 화면이 끝없이 다시 그려져 닫히지 않았다(2026.51.1 워치독 8건).
        ZStack {
            if showResult {
                ResultView(session: session, mode: .voice, staysOnRestart: true, onRestart: {
                    session.reset()
                    showResult = false
                    begin()
                })
            } else {
                practiceScreen
            }
        }
        .navigationBarHidden(true)
        .task {
            await speech.requestPermissions()
            // 시작 인사(배우는 언어) 후 첫 대사 재생
            speech.speak(greeting, language: session.scenario.language) {
                begin()
            }
        }
        .onDisappear {
            speech.stopSpeaking()
            speech.stopListening()
        }
    }

    private var practiceScreen: some View {
        ZStack {
            // 배경 그라데이션
            backgroundGradient

            VStack(spacing: 0) {
                // 상단 바
                topBar
                    .padding(.bottom, 8)

                Spacer()

                // 중앙 대화 영역
                conversationArea

                Spacer()

                // 하단 컨트롤
                bottomControl
                    .leeoShake(trigger: matchFailures)
                    .padding(.bottom, 40)
            }
        }
        // 이 화면은 늘 어둡다. 색 에셋이 다크 값으로 풀리게 한다 (쪽빛 = 듣기, 주황 = 내 차례)
        .environment(\.colorScheme, .dark)
        .sheet(isPresented: $showAddReply, onDismiss: {
            // 대답을 더했으면 바로 이어서 연습한다
            if !choices.isEmpty { continueConversation() }
        }) {
            AddUserReplyView(
                parentNodeId: session.scenario.root.id,
                nextSpeaker: session.scenario.root.speaker == .other ? .me : .other,
                sharedScenario: nil
            )
        }
    }

    /// 배우는 언어로 된 짧은 시작 인사
    private var greeting: String {
        switch session.scenario.language {
        case .indonesian: return "Hai!"
        case .english: return "Hi!"
        case .japanese: return "こんにちは！"
        case .chinese: return "你好！"
        case .spanish: return "¡Hola!"
        case .korean: return "안녕하세요!"
        }
    }

    // MARK: - Background

    private var backgroundGradient: some View {
        LinearGradient(
            colors: backgroundColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.8), value: phase)
    }

    private var backgroundColors: [Color] {
        switch phase {
        // 늘 어두운 화면: 다크 바탕 위에서 듣는 동안은 쪽빛, 내 차례는 주황 기운을 띤다
        case .partnerSpeaking, .processing, .finished, .needsReply:
            return [Brand.paper, Brand.card]
        case .waitingToRecord, .recording:
            return [Brand.paper, Brand.mine]
        case .matched:
            return [Brand.paper, Color(red: 0.10, green: 0.25, blue: 0.15)]
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 12) {
            Button(action: {
                speech.stopSpeaking()
                speech.stopListening()
                dismiss()
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
                    .frame(width: 36, height: 36)
                    .background(.white.opacity(0.1))
                    .clipShape(Circle())
            }
            .accessibilityLabel(Text("닫기"))

            VStack(alignment: .leading, spacing: 2) {
                Text(session.scenario.title.bidiIsolated)
                    .scaledFont(size: 15, weight: .bold)
                    .foregroundColor(.white)
                Text(session.scenario.titleKo.bidiIsolated)
                    .scaledFont(size: 11)
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            // 점수
            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .scaledFont(size: 11)
                    .foregroundColor(Brand.orangeText)
                Text("\(session.score)")
                    .scaledFont(size: 14, weight: .bold)
                    .foregroundColor(.white)
                    .leeoRolling(session.score)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.white.opacity(0.1))
            .cornerRadius(20)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("점수"))
            .accessibilityValue(Text(verbatim: "\(session.score)"))
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    // MARK: - Conversation Area

    private var conversationArea: some View {
        VStack(spacing: 24) {
            // 스피커 아이콘
            speakerIcon

            // 현재 대사
            if let node = session.currentNode {
                VStack(spacing: 12) {
                    Text(node.text.bidiIsolated)
                        .scaledFont(size: 22, weight: .semibold)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)

                    if !node.displayRomanization.isEmpty {
                        Text(node.displayRomanization.bidiIsolated)
                            .scaledFont(size: 14, design: .serif)
                            .italic()
                            .foregroundColor(.white.opacity(0.7))
                    }

                    Text(node.meaning.bidiIsolated)
                        .scaledFont(size: 14)
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(.horizontal, 30)
            }

            // 내 턴일 때 인식된 텍스트
            if phase == .recording || phase == .processing {
                VStack(spacing: 8) {
                    if !speech.recognizedText.isEmpty {
                        Text(speech.recognizedText.bidiIsolated)
                            .scaledFont(size: 16, weight: .medium)
                            .foregroundColor(Brand.orangeText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 30)
                    }
                }
                .transition(.opacity)
            }

            // 매칭 결과
            if phase == .matched, let matched = matchedChoice {
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(Brand.good)
                        Text("매칭됨")
                            .scaledFont(size: 12, weight: .bold)
                            .foregroundColor(Brand.good)
                    }
                    Text(matched.text.bidiIsolated)
                        .scaledFont(size: 15, weight: .medium)
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
    }

    private var speakerIcon: some View {
        ZStack {
            // 외곽 펄스 — 말하는 · 듣는 동안만 그린다. 단계가 바뀌면 고리가 화면에서 빠지면서
            // 반복 애니메이션도 함께 끝난다. 예전에는 값만 1.0 으로 돌려놓아 repeatForever 가
            // 계속 돌았고, 화면이 끝없이 다시 그려져 앱이 종료 요청에 5초 안에 못 답했다(1.0.4 워치독 21건).
            if isPulsing && !reduceMotion {
                PulseRing(color: speakerIconColor)
                    .id(phase)
            } else {
                Circle()
                    .fill(speakerIconColor.opacity(0.1))
                    .frame(width: 120, height: 120)
            }

            Circle()
                .fill(speakerIconColor.opacity(0.2))
                .frame(width: 90, height: 90)

            Image(systemName: speakerIconName)
                .font(.system(size: 36))
                .foregroundColor(.white)
        }
        .accessibilityHidden(true)
    }

    private var isPulsing: Bool { phase == .partnerSpeaking || phase == .recording }

    private var speakerIconColor: Color {
        switch phase {
        case .partnerSpeaking: return Brand.nila
        case .waitingToRecord, .recording: return Brand.orangeText
        case .processing: return Brand.nila
        case .matched: return Brand.good
        case .finished, .needsReply: return Brand.orangeText
        }
    }

    private var speakerIconName: String {
        switch phase {
        case .partnerSpeaking: return "speaker.wave.3.fill"
        case .waitingToRecord: return "mic.fill"
        case .recording: return "mic.fill"
        case .processing: return "ellipsis"
        case .matched: return "checkmark"
        case .finished: return "star.fill"
        case .needsReply: return "text.bubble.fill"
        }
    }

    // MARK: - Bottom Control

    private var bottomControl: some View {
        VStack(spacing: 16) {
            switch phase {
            case .partnerSpeaking:
                Text("상대방이 말하고 있어요...")
                    .scaledFont(size: 14)
                    .foregroundColor(.white.opacity(0.75))

            case .waitingToRecord:
                Text("아래 중 하나로 대답해보세요")
                    .scaledFont(size: 14, weight: .medium)
                    .foregroundColor(.white.opacity(0.85))

                choiceHints

                micButton

            case .recording:
                Text("듣고 있어요…")
                    .scaledFont(size: 14, weight: .medium)
                    .foregroundColor(Brand.orangeText)

                choiceHints

                stopButton

            case .processing:
                ProgressView()
                    .tint(.white)
                Text("매칭 중...")
                    .scaledFont(size: 13)
                    .foregroundColor(.white.opacity(0.75))

            case .matched:
                Text("다음 대화로 넘어갑니다")
                    .scaledFont(size: 14)
                    .foregroundColor(Brand.good.opacity(0.8))

            case .finished:
                Text("대화가 끝났어요!")
                    .scaledFont(size: 16, weight: .semibold)
                    .foregroundColor(.white)

            case .needsReply:
                Text("아직 이어지는 대화가 없어요.")
                    .scaledFont(size: 16, weight: .semibold)
                    .foregroundColor(.white)
                Button { showAddReply = true } label: {
                    Text(session.scenario.root.speaker == .other ? "+ 내 대답 추가하기" : "상대방 대답 추가하기")
                }
                .buttonStyle(MalmunPrimaryButtonStyle())
                .padding(.horizontal, 20)
            }
        }
    }

    private var micButton: some View {
        Button(action: startRecording) {
            ZStack {
                Circle()
                    .fill(Brand.orange.opacity(0.2))
                    .frame(width: 80, height: 80)
                Circle()
                    .fill(Brand.orange)
                    .frame(width: 64, height: 64)
                Image(systemName: "mic.fill")
                    .font(.system(size: 28))
                    .foregroundColor(Brand.onOrange)
            }
        }
        .disabled(!speech.permissionGranted)
        .accessibilityLabel(Text("말하기 시작"))
    }

    private var stopButton: some View {
        Button(action: stopRecordingAndMatch) {
            ZStack {
                Circle()
                    .fill(Brand.bad.opacity(0.2))
                    .frame(width: 80, height: 80)
                Circle()
                    .fill(Brand.badFill)
                    .frame(width: 64, height: 64)
                Image(systemName: "stop.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.white)
            }
        }
        .accessibilityLabel(Text("말하기 멈추기"))
    }

    private var choiceHints: some View {
        VStack(spacing: 8) {
            ForEach(Array(targets.enumerated()), id: \.element.id) { idx, choice in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(idx + 1)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Brand.ink)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Brand.chip))

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 4) {
                            Text(choice.text.bidiIsolated)
                                .scaledFont(size: 14, weight: .semibold)
                                .foregroundColor(.white)
                                .multilineTextAlignment(.leading)
                            if choice.polarity == .positive {
                                Text("+")
                                    .scaledFont(size: 11, weight: .black)
                                    .foregroundColor(Brand.sub)
                                    .accessibilityLabel(Text("긍정"))
                            } else if choice.polarity == .negative {
                                Text("−")
                                    .scaledFont(size: 11, weight: .black)
                                    .foregroundColor(Brand.sub)
                                    .accessibilityLabel(Text("부정"))
                            }
                        }
                        if !choice.displayRomanization.isEmpty {
                            Text(choice.displayRomanization.bidiIsolated)
                                .scaledFont(size: 11, design: .serif)
                                .italic()
                                .foregroundColor(.white.opacity(0.55))
                        }
                        Text(choice.meaning.bidiIsolated)
                            .scaledFont(size: 11)
                            .foregroundColor(.white.opacity(0.65))
                    }

                    Spacer(minLength: 6)

                    Button(action: { previewChoice(choice) }) {
                        Image(systemName: previewChoiceId == choice.id ? "speaker.wave.2.fill" : "play.circle.fill")
                            .scaledFont(size: 18)
                            .foregroundColor(previewChoiceId == choice.id ? Brand.nila : .white.opacity(0.75))
                            .symbolEffect(.bounce, value: previewChoiceId == choice.id)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("듣기"))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.white.opacity(0.07))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(.white.opacity(0.14), lineWidth: 0.5)
                        )
                )
            }
        }
        .padding(.horizontal, 20)
    }


    private func previewChoice(_ choice: ConversationNode) {
        speech.stopListening()
        previewChoiceId = choice.id
        speech.speak(choice.text, language: session.scenario.language) {
            previewChoiceId = nil
        }
    }

    // MARK: - Actions

    private func begin() {
        awaitingOpener = session.scenario.root.speaker == .me
        speakCurrentNode()
    }

    private func speakCurrentNode() {
        guard let node = session.currentNode else { finish(); return }
        if node.speaker == .other {
            phase = .partnerSpeaking
            speech.speak(node.text, language: session.scenario.language) {
                continueConversation()
            }
        } else if awaitingOpener {
            // 내가 먼저 여는 대화 — 첫 줄부터 말해 본다
            startRecording()
        } else {
            continueConversation()
        }
    }

    /// 지금 줄이 끝난 뒤: 이어질 줄이 없으면 마치고, 상대 차례면 상대가 하나를 골라 말하고, 아니면 내가 말한다.
    private func continueConversation() {
        let next = choices
        if next.isEmpty {
            finish()
        } else if next.allSatisfy({ $0.speaker == .other }), let reply = next.randomElement() {
            withAnimation(.spring(response: 0.35)) {
                session.choose(reply)
            }
            speakCurrentNode()
        } else {
            startRecording()
        }
    }

    private func finish() {
        // 첫 줄만 있는 장면(막 만든 내 스몰토크)은 연습할 것이 없다 — 결과 대신 대답을 더하게 한다
        guard session.currentPath.count > 1 else {
            phase = .needsReply
            return
        }
        phase = .finished
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            showResult = true
        }
    }

    private func startRecording() {
        withAnimation(.spring(response: 0.3)) {
            phase = .recording
        }
        do {
            try speech.startListening(onSilence: { [self] in
                // 정적 감지 → 자동으로 매칭 진행
                performMatch()
            })
        } catch {
            phase = .waitingToRecord
        }
    }

    private func stopRecordingAndMatch() {
        speech.stopListening()
        performMatch()
    }

    private func performMatch() {
        withAnimation(.spring(response: 0.3)) {
            phase = .processing
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            if let matched = speech.bestMatch(from: targets) {
                matchedChoice = matched
                withAnimation(.spring(response: 0.35)) {
                    phase = .matched
                    // 첫 줄은 이미 대화에 들어 있다 — 말해 본 것으로만 친다
                    if awaitingOpener { awaitingOpener = false } else { session.choose(matched) }
                }

                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    matchedChoice = nil
                    speakCurrentNode()
                }
            } else {
                // 매칭 실패 → 다시 시도
                matchFailures += 1
                withAnimation(.spring(response: 0.3)) {
                    phase = .waitingToRecord
                }
            }
        }
    }
}

/// 숨 쉬듯 커졌다 작아지는 고리. 화면에 있는 동안만 돈다.
private struct PulseRing: View {
    let color: Color
    @State private var expanded = false

    var body: some View {
        Circle()
            .fill(color.opacity(0.1))
            .frame(width: 120, height: 120)
            .scaleEffect(expanded ? 1.15 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                    expanded = true
                }
            }
    }
}
