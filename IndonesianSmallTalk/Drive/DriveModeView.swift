import AppIntents
import LeeoKit
import SwiftUI

/// 퇴근길 모드 화면. 출발 전에 고르고 누르면, 그다음은 소리와 운전대 버튼으로 진행된다.
struct DriveModeView: View {
    @ObservedObject private var session = DriveSession.shared
    @ObservedObject private var pro = MalmunPro.shared
    @AppStorage(DriveSettings.sourceKey) private var sourceRaw = DriveSource.review.rawValue
    @AppStorage(DriveSettings.rateKey) private var rate = 0.9
    @AppStorage(DriveSettings.gapKey) private var gap = 1.0
    @AppStorage(DriveSettings.repeatKey) private var repeatTwice = true
    @AppStorage(DriveSettings.voiceKey) private var voiceOn = true
    @AppStorage(DriveSettings.guideSeenKey) private var guideSeen = false
    @State private var showGuide = false
    /// 장면 고르기 목록 (열 때 한 번 만든다). nil 이면 닫혀 있다
    @State private var scenePicker: ScenePicker?
    @State private var voiceDenied = false
    /// 소스별 장면 수 (화면이 뜰 때 한 번 센다 — 그릴 때마다 세면 무겁다)
    @State private var counts: [DriveSource: Int] = [:]

    private var source: DriveSource { DriveSource(rawValue: sourceRaw) ?? .review }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                nowPlayingCard
                controls
                if (counts[source] ?? 0) > 1 { scenePickerRow }
                if let left = pro.driveScenesLeft {
                    freeLimitRow(left: left)
                }
                if !session.isActive || !session.isPlaying {
                    sourcePicker
                    settingsCard
                }
                guideCard
                Color.clear.frame(height: 80)
            }
            .padding(.horizontal, 18)
            .padding(.top, 12)
        }
        .background(Brand.paper)
        .navigationTitle("퇴근길 모드")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showGuide) { DriveGuideSheet() }
        .sheet(item: $scenePicker) { picker in
            DriveScenePickerSheet(picker: picker) { index in
                Task { await startWithPermission(at: index) }
            }
        }
        .onAppear {
            // 처음 열면 차에서 쓰는 법(자동 시작·목소리 조작)을 한 번 보여 준다.
            if !guideSeen {
                guideSeen = true
                showGuide = true
            }
            counts = Dictionary(uniqueKeysWithValues: DriveSource.allCases.map { ($0, DriveContent.lessons(for: $0).count) })
        }
        .onDisappear { pro.showPendingCommuteOffer() }
    }

    // MARK: Now playing

    private var nowPlayingCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text(AppLanguage.learning.flag)
                Text(session.lesson?.title ?? String(localized: "출발 전에 눌러 두세요"))
                    .scaledFont(size: 14, weight: .semibold)
                    .foregroundColor(.white.opacity(0.85))
                    .singleLine()
                Spacer()
                if session.isActive {
                    Text("\(session.lessonPosition.index)/\(session.lessonPosition.count)")
                        .scaledFont(size: 12, weight: .semibold).monospacedDigit()
                        .foregroundColor(.white.opacity(0.6))
                        .leeoRolling(session.lessonPosition.index)
                }
            }

            phaseBadge

            VStack(alignment: .leading, spacing: 8) {
                Text(primaryText.bidiIsolated)
                    .scaledFont(size: 26, weight: .bold, design: .rounded)
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .animation(.easeInOut(duration: 0.2), value: primaryText)
                if !secondaryText.isEmpty {
                    Text(secondaryText.bidiIsolated)
                        .scaledFont(size: 16)
                        .foregroundColor(.white.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
            .accessibilityElement(children: .combine)

            if session.phase == .yourTurn, session.voiceActive {
                HStack(spacing: 6) {
                    Image(systemName: "waveform")
                        .symbolEffect(.variableColor.iterative)
                    Text(session.heardText.isEmpty ? String(localized: "듣고 있어요…") : session.heardText)
                        .lineLimit(2)
                }
                .scaledFont(size: 14, weight: .medium)
                .foregroundColor(Brand.orangeText)
            } else if let result = session.lastResult {
                resultBadge(result)
            }

            if session.isActive {
                // 한 줄에 다 안 들어가면(글자를 키웠거나 말이 긴 언어) 줄여 쓰지 않고 세로로 쌓는다
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) { stats }
                    VStack(alignment: .leading, spacing: 4) { stats }
                }
                .scaledFont(size: 12, weight: .medium)
                .lineLimit(1)
                .foregroundColor(Brand.sub)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [Brand.card, Brand.paper],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        // 이 카드는 늘 어둡다. 색 에셋이 다크 값으로 풀리게 한다 (쪽빛 = 듣기, 주황 = 내 차례)
        .environment(\.colorScheme, .dark)
    }

    private var primaryText: String {
        guard let line = session.line else {
            return session.isActive ? (session.lesson?.title ?? "") : String(localized: "뜻을 듣고, 먼저 말해 보고, 정답을 들어요")
        }
        switch session.phase {
        case .yourTurn: return line.meaning
        case .listening where line.role == .speak: return line.meaning
        default: return line.text
        }
    }

    private var secondaryText: String {
        guard let line = session.line else { return "" }
        switch session.phase {
        case .yourTurn: return ""
        case .listening where line.role == .speak: return ""
        default: return line.meaning
        }
    }

    @ViewBuilder
    private func resultBadge(_ result: DriveSession.AttemptResult) -> some View {
        let (label, icon, color): (LocalizedStringKey, String, Color) = {
            switch result {
            case .good: return ("좋아요!", "hand.thumbsup.fill", Brand.good)
            case .close: return ("거의 맞았어요", "checkmark.circle", Brand.orangeText)
            case .missed: return ("정답을 듣고 따라 해 보세요", "ear", .white.opacity(0.8))
            }
        }()
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(label)
            if !session.heardText.isEmpty, result != .good {
                Text("· \(session.heardText.bidiIsolated)").lineLimit(1).opacity(0.7)
            }
        }
        .scaledFont(size: 13, weight: .semibold)
        .foregroundColor(color)
    }

    @ViewBuilder
    private var phaseBadge: some View {
        let (label, icon, color): (LocalizedStringKey, String, Color) = {
            switch session.phase {
            case .yourTurn: return ("말해 보세요", "mic.fill", Brand.orangeText)
            case .answer: return ("정답", "checkmark.bubble.fill", Brand.good)
            case .listening: return session.line?.role == .speak ? ("어떻게 말할까요?", "questionmark.bubble.fill", Brand.orangeText) : ("상대방", "person.wave.2.fill", Brand.nila)
            case .intro: return ("다음 장면", "sparkles", .white)
            case .idle, .finished: return ("준비", "car.fill", .white)
            }
        }()
        HStack(spacing: 5) {
            Image(systemName: icon)
            Text(label)
        }
        .scaledFont(size: 12, weight: .bold)
        .foregroundColor(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.16)))
    }

    // MARK: Controls

    private var controls: some View {
        HStack(spacing: 18) {
            controlButton(icon: "gobackward", label: "한 번 더", size: 64) { session.previous() }
                .disabled(!session.isActive)
            Button {
                if session.isActive { session.toggle() } else { Task { await startWithPermission() } }
            } label: {
                Image(systemName: session.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundColor(Brand.onOrange)
                    .frame(width: 96, height: 96)
                    .background(Circle().fill(Brand.orange))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(session.isPlaying ? Text("일시정지") : Text("재생"))
            controlButton(icon: "forward.end.fill", label: "다음 문장", size: 64) { session.next() }
                .disabled(!session.isActive)
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .topTrailing) {
            if session.isActive {
                Button { session.stop() } label: {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Brand.sub)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Brand.card))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("끝내기"))
            }
        }
    }

    @ViewBuilder
    private var stats: some View {
        Label {
            Text("오늘 \(session.linesDone)문장").leeoRolling(session.linesDone)
        } icon: {
            Image(systemName: "checkmark.circle.fill")
        }
        if session.voiceActive {
            Label {
                Text("맞힌 문장 \(session.correctCount)").leeoRolling(session.correctCount)
            } icon: {
                Image(systemName: "star.fill")
            }
            Label {
                Text("목소리 조작 켜짐")
            } icon: {
                Image(systemName: "mic.fill")
            }
        }
    }

    /// 무료 사용자: 오늘 남은 장면 수 + Pro 안내
    private func freeLimitRow(left: Int) -> some View {
        Button { pro.showPaywall(.commute) } label: {
            HStack(spacing: 10) {
                Image(systemName: left == 0 ? "lock.fill" : "gift.fill")
                    .foregroundColor(Brand.nila)
                VStack(alignment: .leading, spacing: 2) {
                    (left == 0 ? Text("오늘 무료 장면을 다 들었어요") : Text("오늘 무료 장면 \(left)개 남음"))
                        .scaledFont(size: 14, weight: .semibold)
                        .foregroundColor(Brand.ink)
                    Text("말문 Pro는 하루 제한 없이 들을 수 있어요")
                        .scaledFont(size: 12)
                        .foregroundColor(Brand.sub)
                }
                Spacer()
                Text("Pro")
                    .scaledFont(size: 12, weight: .heavy)
                    .foregroundColor(Brand.onOrange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Brand.orange))
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(Brand.card))
        }
        .buttonStyle(.plain)
    }

    /// 목소리 조작이 켜져 있으면 처음 한 번 마이크·음성 인식 허락을 받고 시작한다.
    /// `index` 를 주면 그 장면부터 듣는다.
    private func startWithPermission(at index: Int? = nil) async {
        if let index, session.isActive, session.source == source {
            session.jump(toLesson: index)
            return
        }
        if voiceOn, DriveVoiceListener.needsPermission {
            let ok = await DriveVoiceListener.requestPermission()
            if !ok { voiceDenied = true }
        }
        session.start(source, lessonIndex: index)
        // 화면에서 시작한 것도 Siri 에 알린다 — 다음엔 Siri 가 먼저 권한다.
        _ = try? await IntentDonationManager.shared.donate(intent: StartDriveIntent())
    }

    private func controlButton(icon: String, label: LocalizedStringKey, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .frame(width: size, height: size)
                    .background(Circle().fill(Brand.card))
                Text(label).scaledFont(size: 11, weight: .medium)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundColor(Brand.ink)
        }
        .buttonStyle(.plain)
    }

    // MARK: Scene picker

    /// 늘 처음부터 차례로만 듣지 않고, 듣고 싶은 장면을 골라 거기서부터 듣는다.
    private var scenePickerRow: some View {
        Button {
            let listening = session.isActive && session.source == source
            let current = listening
                ? session.lessonPosition.index - 1
                : UserDefaults.standard.integer(forKey: DriveSettings.cursorKey(source, .learning))
            scenePicker = ScenePicker(titles: session.lessonTitles(for: source), current: current)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "list.bullet")
                    .frame(width: 26)
                    .foregroundColor(Brand.nila)
                Text("다른 장면 고르기").foregroundColor(Brand.ink)
                Spacer()
                Image(systemName: "chevron.forward")
                    .scaledFont(size: 12, weight: .medium)
                    .foregroundColor(Brand.sub)
            }
            .scaledFont(size: 15)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(Brand.card))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Setup

    private var sourcePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("무엇을 들을까요?").accessibilityAddTraits(.isHeader)
                .scaledFont(size: 13, weight: .bold)
                .foregroundColor(Brand.sub)
            VStack(spacing: 0) {
                ForEach(DriveSource.allCases) { src in
                    let count = counts[src] ?? 0
                    Button {
                        sourceRaw = src.rawValue
                        if session.isActive { session.start(src) }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: src.icon)
                                .frame(width: 26)
                                .foregroundColor(Brand.nila)
                            Text(src.title).foregroundColor(Brand.ink)
                            Spacer()
                            Text(count == 0 ? String(localized: "아직 없음") : String(localized: "장면 \(count)개", locale: .app))
                                .scaledFont(size: 12)
                                .foregroundColor(Brand.sub)
                            if source == src {
                                Image(systemName: "checkmark").foregroundColor(Brand.nila)
                            }
                        }
                        .scaledFont(size: 15)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(source == src ? .isSelected : [])
                    .disabled(count == 0)
                    .opacity(count == 0 ? 0.45 : 1)
                    if src != DriveSource.allCases.last { Divider().padding(.leading, 52) }
                }
            }
            .background(RoundedRectangle(cornerRadius: 16).fill(Brand.card))
        }
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("듣기 설정").accessibilityAddTraits(.isHeader)
                .scaledFont(size: 13, weight: .bold)
                .foregroundColor(Brand.sub)
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("말 빠르기")
                        Spacer()
                        (rate < 0.8 ? Text("천천히") : rate > 1.0 ? Text("빠르게") : Text("보통"))
                            .foregroundColor(Brand.sub)
                    }
                    Slider(value: $rate, in: 0.6...1.2, step: 0.05)
                        .accessibilityLabel(Text("말 빠르기"))
                        .accessibilityValue(rate < 0.8 ? Text("천천히") : rate > 1.0 ? Text("빠르게") : Text("보통"))
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("말해 볼 시간")
                        Spacer()
                        (gap < 0.9 ? Text("짧게") : gap > 1.3 ? Text("넉넉히") : Text("보통"))
                            .foregroundColor(Brand.sub)
                    }
                    Slider(value: $gap, in: 0.6...2.0, step: 0.1)
                        .accessibilityLabel(Text("말해 볼 시간"))
                        .accessibilityValue(gap < 0.9 ? Text("짧게") : gap > 1.3 ? Text("넉넉히") : Text("보통"))
                }
                Toggle("정답을 한 번 더 듣기", isOn: $repeatTwice)
                VStack(alignment: .leading, spacing: 4) {
                    Toggle("목소리로 조작", isOn: $voiceOn)
                        .onChange(of: voiceOn) { _, on in
                            guard on, DriveVoiceListener.needsPermission else { return }
                            Task { voiceDenied = !(await DriveVoiceListener.requestPermission()) }
                        }
                    Text("말해 볼 차례에만 폰 마이크로 들어요. 맞게 말하면 알려 주고, \"다음\" \"다시\" \"천천히\" \"그만\" 을 알아들어요. 들은 말은 기기 밖으로 보내지 않아요.")
                        .scaledFont(size: 12)
                        .foregroundColor(Brand.sub)
                    if voiceOn, voiceDenied || (!DriveVoiceListener.isAuthorized && !DriveVoiceListener.needsPermission) {
                        Button("마이크·음성 인식 허락하러 가기") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                        }
                        .scaledFont(size: 12, weight: .semibold)
                    }
                }
            }
            .scaledFont(size: 15)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 16).fill(Brand.card))
        }
    }

    private var guideCard: some View {
        Button { showGuide = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "car.side.fill")
                    .font(.system(size: 22))
                    .foregroundColor(Brand.nila)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Brand.nila.opacity(0.12)))
                VStack(alignment: .leading, spacing: 3) {
                    Text("차에서 쓰는 법")
                        .scaledFont(size: 15, weight: .semibold)
                        .foregroundColor(Brand.ink)
                    Text("연결하면 저절로 시작 · 목소리 조작 · Siri")
                        .scaledFont(size: 12)
                        .foregroundColor(Brand.sub)
                }
                Spacer()
                Image(systemName: "chevron.forward")
                    .scaledFont(size: 12, weight: .medium)
                    .foregroundColor(Brand.sub)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(Brand.card))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Scene picker

struct ScenePicker: Identifiable {
    let id = UUID()
    let titles: [String]
    /// 지금 듣는(또는 이어 들을) 장면
    let current: Int
}

/// 퇴근길에 들을 장면을 고른다. 고른 장면부터 차례로 이어진다.
private struct DriveScenePickerSheet: View {
    let picker: ScenePicker
    let onPick: (Int) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List(Array(picker.titles.enumerated()), id: \.offset) { index, title in
                    Button {
                        onPick(index)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Text(verbatim: "\(index + 1)")
                                .monospacedDigit()
                                .foregroundColor(Brand.sub)
                                .frame(minWidth: 28, alignment: .leading)
                            Text(title.bidiIsolated)
                                .foregroundColor(Brand.ink)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            if index == picker.current {
                                Image(systemName: "speaker.wave.2.fill").foregroundColor(Brand.nila)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(index == picker.current ? .isSelected : [])
                    .id(index)
                }
                .onAppear { proxy.scrollTo(picker.current, anchor: .center) }
            }
            .navigationTitle("다른 장면 고르기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("닫기", systemImage: "xmark") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Guide

/// 차에서 쓰는 법. 퇴근길 모드를 처음 열 때 한 번 저절로 뜬다.
struct DriveGuideSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private var commandExamples: [(DriveCommand, LocalizedStringKey)] {
        [(.next, "다음 문장"), (.again, "같은 문장 한 번 더"), (.slower, "말을 느리게"),
         (.faster, "말을 빠르게"), (.nextScene, "다음 장면으로"), (.stop, "멈추기")]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("손대지 않고, 목소리로").accessibilityAddTraits(.isHeader)
                        .scaledFont(size: 24, weight: .bold)
                    Text("한 번만 설정해 두면 차에 타서 폰을 연결하는 것만으로 시작되고, 그다음은 말로 조작해요.")
                        .scaledFont(size: 14)
                        .foregroundColor(Brand.sub)

                    step(1, icon: "cable.connector", title: "폰을 차에 연결",
                         detail: "블루투스나 CarPlay로 연결하면 소리가 차 스피커로 나와요. 차 화면의 '지금 재생'에 지금 문장이 보여요.")

                    step(2, icon: "bolt.car.fill", title: "연결하면 저절로 시작 (한 번만 설정)",
                         detail: "단축어 앱 ▸ 자동화 ▸ + ▸ 'CarPlay' (또는 '블루투스' ▸ 내 차) ▸ '연결될 때' ▸ '즉시 실행' ▸ 동작에서 '말문 · 퇴근길 연습 시작' 을 고르세요.") {
                        Button {
                            if let url = URL(string: "shortcuts://") { openURL(url) }
                        } label: {
                            Label("단축어 앱 열기", systemImage: "arrow.up.forward.app")
                                .scaledFont(size: 14, weight: .semibold)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Brand.nilaFill)
                    }

                    step(3, icon: "waveform", title: "말해 볼 차례에 말로 조작",
                         detail: "딩 소리가 나면 문장을 말해 보세요. 맞으면 \"좋아요\" 라고 알려 줘요. 그때 이렇게 말해도 돼요.") {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(commandExamples, id: \.0) { cmd, meaning in
                                HStack(spacing: 8) {
                                    Text("\"\(cmd.spokenWords.first ?? "")\"")
                                        .scaledFont(size: 14, weight: .bold)
                                    Text(meaning)
                                        .scaledFont(size: 13)
                                        .foregroundColor(Brand.sub)
                                }
                            }
                        }
                    }

                    step(4, icon: "mic.circle.fill", title: "언제든 Siri 로",
                         detail: "멈춰 있거나 다른 소리가 날 때는 Siri 에게 말하세요. \"말문 계속\" \"말문 다음\" \"말문 다시\" \"말문 연습 멈춰\"") {
                        SiriTipView(intent: StartDriveIntent())
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Label("운전 중에는 화면을 만지지 마세요. 운전대의 다음·이전·재생 버튼도 쓸 수 있어요.", systemImage: "exclamationmark.triangle.fill")
                            .foregroundColor(Brand.bad)
                        Label("내비게이션 안내가 나오면 잠깐 멈췄다가 이어서 들려줘요.", systemImage: "location.fill")
                            .foregroundColor(Brand.sub)
                    }
                    .scaledFont(size: 13)
                    .padding(.top, 4)
                }
                .padding(20)
            }
            .background(Brand.paper)
            .navigationTitle("차에서 쓰는 법")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("닫기", systemImage: "xmark") { dismiss() } }
            }
        }
    }

    private func step<Extra: View>(_ n: Int, icon: String, title: LocalizedStringKey, detail: LocalizedStringKey,
                                   @ViewBuilder extra: () -> Extra = { EmptyView() }) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle().fill(Brand.nilaFill).frame(width: 32, height: 32)
                Text("\(n)").font(.system(size: 15, weight: .bold)).foregroundColor(.white)
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: icon).foregroundColor(Brand.nila)
                    Text(title).scaledFont(size: 16, weight: .bold)
                }
                Text(detail)
                    .scaledFont(size: 13)
                    .foregroundColor(Brand.sub)
                    .fixedSize(horizontal: false, vertical: true)
                extra()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Brand.card))
    }
}
