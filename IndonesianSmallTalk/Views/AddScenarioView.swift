import SwiftUI

enum ScenarioEditTarget {
    case local(UserScenario)
    case shared(SharedScenario)
}

struct AddScenarioView: View {
    var editing: ScenarioEditTarget? = nil

    @EnvironmentObject var store: UserScenarioStore
    @EnvironmentObject var sharedStore: SharedScenarioStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speech = SpeechManager()

    @State private var title: String
    @State private var titleKo: String
    @State private var description: String
    @State private var emoji: String
    @State private var difficulty: ConversationScenario.Difficulty
    @State private var openerSpeakerIsOther: Bool
    @State private var openingIndonesian: String
    @State private var openingKorean: String
    @State private var openingRomanization: String
    @State private var shareWithFriends: Bool
    @State private var permissionAsked = false
    @State private var saving = false
    @State private var saveError: String?
    @ObservedObject private var pro = MalmunPro.shared
    /// 이 시트 위에 띄우는 페이월 (앱 맨 아래 시트는 이 시트 위로 못 뜬다)
    @State private var paywallFeature: ProFeature?

    init(editing: ScenarioEditTarget? = nil) {
        self.editing = editing
        switch editing {
        case .local(let s):
            _title = State(initialValue: s.title)
            _titleKo = State(initialValue: s.titleKo)
            _description = State(initialValue: s.description)
            _emoji = State(initialValue: s.emoji)
            _difficulty = State(initialValue: ConversationScenario.Difficulty(rawValue: s.difficultyRaw) ?? .beginner)
            _openerSpeakerIsOther = State(initialValue: s.openerSpeakerIsOther)
            _openingIndonesian = State(initialValue: s.openingIndonesian)
            _openingKorean = State(initialValue: s.openingKorean)
            _openingRomanization = State(initialValue: s.openingRomanization)
            _shareWithFriends = State(initialValue: false)  // 로컬 → 공유 전환은 v2 (지금은 수정만)
        case .shared(let s):
            _title = State(initialValue: s.title)
            _titleKo = State(initialValue: s.titleKo)
            _description = State(initialValue: s.description)
            _emoji = State(initialValue: s.emoji)
            _difficulty = State(initialValue: ConversationScenario.Difficulty(rawValue: s.difficultyRaw) ?? .beginner)
            _openerSpeakerIsOther = State(initialValue: s.openerSpeakerIsOther)
            _openingIndonesian = State(initialValue: s.openingIndonesian)
            _openingKorean = State(initialValue: s.openingKorean)
            _openingRomanization = State(initialValue: s.openingRomanization)
            _shareWithFriends = State(initialValue: true)  // 이미 공유됨, 토글 잠금
        case .none:
            _title = State(initialValue: "")
            _titleKo = State(initialValue: "")
            _description = State(initialValue: "")
            _emoji = State(initialValue: "💬")
            _difficulty = State(initialValue: .beginner)
            _openerSpeakerIsOther = State(initialValue: true)
            _openingIndonesian = State(initialValue: "")
            _openingKorean = State(initialValue: "")
            _openingRomanization = State(initialValue: "")
            _shareWithFriends = State(initialValue: false)
        }
    }

    private let emojiChoices = ["💬", "🌅", "☀️", "☕️", "💼", "🍜", "🚌", "🛒", "🎬", "🏖️", "🌧️", "🎉", "🤝", "📱"]

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        EncouragementBanner(tone: .scenario)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                    }

                    Section("스몰토크 정보") {
                        HStack {
                            Text("이모지").font(.subheadline).foregroundColor(Brand.sub)
                            Spacer()
                            Menu {
                                ForEach(emojiChoices, id: \.self) { e in
                                    Button(action: { emoji = e }) { Text(e) }
                                }
                            } label: {
                                Text(emoji).font(.system(size: 28))
                            }
                        }
                        TextField(String(localized: "제목 (\(AppLanguage.learning.localizedName)) — 예: \(AppLanguage.learning.sampleTitle)"), text: $title)
                        TextField("제목 뜻 — 예: 시장에서", text: $titleKo)
                        TextField("간단한 설명", text: $description, axis: .vertical)
                            .lineLimit(1...3)
                        Picker("난이도", selection: $difficulty) {
                            ForEach([ConversationScenario.Difficulty.beginner, .intermediate, .advanced], id: \.self) { d in
                                Text(d.labelKo).tag(d)
                            }
                        }
                    }

                    Section {
                        Picker("누가 먼저 말해요?", selection: $openerSpeakerIsOther) {
                            Text("상대방").tag(true)
                            Text("나").tag(false)
                        }
                        .pickerStyle(.segmented)
                    } footer: {
                        Text("작은 대화는 보통 상대방이 먼저 말을 거는 상황에서 시작해요.")
                            .font(.footnote)
                    }

                    Section("첫 마디") {
                        HStack(alignment: .top, spacing: 8) {
                            TextField(String(localized: "\(AppLanguage.learning.localizedName) — 예: \(AppLanguage.learning.sampleOpener)"), text: $openingIndonesian, axis: .vertical)
                                .lineLimit(1...3)
                                .autocorrectionDisabled()
                            Button(action: toggleDictation) {
                                Image(systemName: speech.isListening ? "stop.circle.fill" : "mic.fill")
                                    .scaledFont(size: 22)
                                    .foregroundColor(speech.isListening ? Brand.bad : Brand.nila)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(speech.isListening ? Text("받아쓰기 멈추기") : Text("받아쓰기"))
                            .disabled(!speech.permissionGranted && permissionAsked)
                        }
                        if speech.isListening {
                            Text("듣는 중… 말이 끝나면 자동 종료").font(.subheadline).foregroundColor(Brand.sub)
                        }
                        TextField("뜻 — 예: 안녕하세요!", text: $openingKorean, axis: .vertical)
                            .lineLimit(1...3)
                        // 한글 발음은 한국어 화면에서만 받는다
                        if AppLanguage.showsHangulRomanization {
                            TextField(String(localized: "발음 (선택) — 예: \(AppLanguage.learning.sampleOpenerHangul)"), text: $openingRomanization)
                        }
                    }

                    Section {
                        if editing == nil {
                            Toggle(isOn: $shareWithFriends) {
                                HStack(spacing: 6) {
                                    Image(systemName: "person.2.fill").foregroundColor(Brand.nila)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("친구와 함께 보기").scaledFont(size: 14, weight: .medium)
                                        Text("iCloud 로 공유 — 만든 후 카드에서 공유 링크 보내기")
                                            .scaledFont(size: 11).foregroundColor(Brand.sub)
                                    }
                                }
                            }
                        } else {
                            HStack(spacing: 6) {
                                Image(systemName: shareWithFriends ? "person.2.fill" : "lock.fill")
                                    .foregroundColor(shareWithFriends ? Brand.nila : .secondary)
                                (shareWithFriends ? Text("친구와 함께 보는 시나리오") : Text("내 기기에만 저장"))
                                    .scaledFont(size: 13)
                                    .foregroundColor(Brand.sub)
                            }
                        }
                        if let saveError {
                            Text(saveError).font(.subheadline).foregroundColor(Brand.bad)
                        }
                    }

                    Section {
                        (editing == nil
                            ? Text("저장 후 연습 화면에서 '+ 내 대답 추가하기'로 답변을 하나씩 늘릴 수 있어요.")
                            : Text("이 시나리오의 첫 마디·메타데이터를 수정합니다. 추가된 응답은 그대로 유지돼요."))
                            .font(.subheadline)
                            .foregroundColor(Brand.sub)
                    }
                }
                .listRowBackground(Brand.card)
            }
            .scrollContentBackground(.hidden)
            .background(Brand.paper)
            .navigationTitle(navTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if saving {
                        ProgressView()
                    } else {
                        Button("저장") { save() }
                            .disabled(!isValid)
                    }
                }
            }
            .task {
                if !permissionAsked {
                    permissionAsked = true
                    await speech.requestPermissions()
                }
            }
            // 친구와 나누기는 Pro — 켜려 하면 페이월, 사고 돌아오면 켜 둔다.
            .onChange(of: shareWithFriends) { _, on in
                if on, !pro.allows(.share) {
                    shareWithFriends = false
                    paywallFeature = .share
                }
            }
            .malmunPaywall($paywallFeature) { feature in
                switch feature {
                case .share: shareWithFriends = true
                case .scenarios: saveLocal()
                default: break
                }
            }
            .onChange(of: speech.recognizedText) { _, newValue in
                if speech.isListening, !newValue.isEmpty {
                    openingIndonesian = newValue
                }
            }
        }
    }

    private var isValid: Bool {
        !trimmed(title).isEmpty
            && !trimmed(titleKo).isEmpty
            && !trimmed(openingIndonesian).isEmpty
            && !trimmed(openingKorean).isEmpty
    }

    private func toggleDictation() {
        if speech.isListening {
            speech.stopListening()
            return
        }
        do {
            try speech.startListening(onSilence: nil)
        } catch {
            print("Dictation start failed: \(error)")
        }
    }

    private var navTitle: String {
        switch editing {
        case .none: return String(localized: "새 스몰토크")
        case .some: return String(localized: "스몰토크 수정")
        }
    }

    private func save() {
        switch editing {
        case .local(var existing):
            existing.title = trimmed(title)
            existing.titleKo = trimmed(titleKo)
            existing.description = trimmed(description)
            existing.emoji = emoji
            existing.difficultyRaw = difficulty.rawValue
            existing.openerSpeakerIsOther = openerSpeakerIsOther
            existing.openingIndonesian = trimmed(openingIndonesian)
            existing.openingKorean = trimmed(openingKorean)
            existing.openingRomanization = trimmed(openingRomanization)
            store.update(existing)
            dismiss()

        case .shared(var existing):
            existing.title = trimmed(title)
            existing.titleKo = trimmed(titleKo)
            existing.description = trimmed(description)
            existing.emoji = emoji
            existing.difficultyRaw = difficulty.rawValue
            existing.openerSpeakerIsOther = openerSpeakerIsOther
            existing.openingIndonesian = trimmed(openingIndonesian)
            existing.openingKorean = trimmed(openingKorean)
            existing.openingRomanization = trimmed(openingRomanization)
            saving = true
            saveError = nil
            Task {
                let ok = await sharedStore.update(existing)
                await MainActor.run {
                    saving = false
                    if ok { dismiss() }
                    else { saveError = sharedStore.lastError ?? String(localized: "저장 실패") }
                }
            }

        case .none:
            if shareWithFriends { saveShared() } else { saveLocal() }
        }
    }

    private func saveLocal() {
        // 직접 만든 시나리오는 무료로 3개까지. 더 만들려면 Plus — 사고 돌아오면 이어서 저장한다.
        guard pro.canAddScenario(currentCount: store.allScenarios.count) else {
            paywallFeature = .scenarios
            return
        }
        let s = UserScenario(
            title: trimmed(title),
            titleKo: trimmed(titleKo),
            description: trimmed(description),
            emoji: emoji,
            difficultyRaw: difficulty.rawValue,
            openerSpeakerIsOther: openerSpeakerIsOther,
            openingIndonesian: trimmed(openingIndonesian),
            openingKorean: trimmed(openingKorean),
            openingRomanization: trimmed(openingRomanization)
        )
        store.add(s)
        dismiss()
    }

    private func saveShared() {
        saving = true
        saveError = nil
        let scenario = SharedScenario(
            id: UUID(),
            title: trimmed(title),
            titleKo: trimmed(titleKo),
            description: trimmed(description),
            emoji: emoji,
            difficultyRaw: difficulty.rawValue,
            openerSpeakerIsOther: openerSpeakerIsOther,
            openingIndonesian: trimmed(openingIndonesian),
            openingKorean: trimmed(openingKorean),
            openingRomanization: trimmed(openingRomanization),
            createdAt: Date(),
            ownedByMe: true,
            zoneID: nil,
            ownerDisplay: nil
        )
        Task {
            let success = await sharedStore.add(scenario)
            await MainActor.run {
                saving = false
                if success {
                    dismiss()
                } else {
                    saveError = sharedStore.lastError ?? String(localized: "저장에 실패했어요. iCloud 로그인을 확인해주세요.")
                }
            }
        }
    }

    private func trimmed(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
