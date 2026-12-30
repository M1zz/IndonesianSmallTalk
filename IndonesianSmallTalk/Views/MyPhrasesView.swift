import SwiftUI
import LeeoKit

/// 내 표현 탭. 새 디자인(`design.new`)에서는 **표현 / 내가 만든 장면** 두 칸이고 단어장은 표현 칸의 한 줄이다.
/// 지금 화면에서는 위 막대의 숙어 / 단어장 두 칸이다.
struct MyPhrasesView: View {
    @AppStorage(LeeoPreview.key("design.new")) private var newDesign = false
    @EnvironmentObject var store: PhraseStore
    @EnvironmentObject var vocabStore: VocabularyStore
    @StateObject private var speech = SpeechManager()
    @State private var practicing: MyPhrase?
    @State private var editing: MyPhrase?
    @State private var selectedTab = MyPhrasesView.initialTab

    /// 스크린샷 장면 `vocabulary` 는 단어장 쪽을 먼저 연다
    private static var initialTab: Int {
        #if DEBUG
        if ScreenshotScene.current == .vocabulary { return 1 }
        #endif
        return 0
    }
    /// 새 디자인: 내가 만든 장면 칸을 보고 있는지 · 단어장을 열었는지
    @State private var showsScenes = MyPhrasesView.startsOnScenes
    @State private var showVocab = MyPhrasesView.initialTab == 1
        && UserDefaults.standard.bool(forKey: LeeoPreview.key("design.new"))

    private static var startsOnScenes: Bool {
        #if DEBUG
        if ScreenshotScene.current == .mine { return true }
        #endif
        return false
    }
    @State private var showAddVocab = false
    @State private var editingVocab: VocabWord?
    @State private var showFlashcard = false
    @State private var showDialog = false
    @State private var showImport = false
    @State private var showAddPhrase = false

    var body: some View {
        Group {
            if newDesign {
                timetableBody
            } else {
                ZStack {
                    if selectedTab == 0 { phrasesContent } else { vocabularyContent }
                }
                .leeoPan(selectedTab)
            }
        }
        .navigationTitle("내 표현")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(newDesign ? .hidden : .automatic, for: .navigationBar)
        .navigationDestination(isPresented: $showVocab) {
            vocabularyContent
                .navigationTitle("단어장")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { vocabularyButtons } }
        }
        .toolbar {
            // 새 디자인은 위 막대를 쓰지 않는다 (제목과 두 칸이 화면 안에 있다)
            if !newDesign {
            ToolbarItem(placement: .principal) {
                Picker("", selection: $selectedTab) {
                    Text("숙어").tag(0)
                    Text("단어장").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 160)
            }
            ToolbarItem(placement: .topBarLeading) {
                Button { showImport = true } label: {
                    Image(systemName: "square.and.arrow.down")
                }
                .accessibilityLabel("학습 노트 가져오기")
            }
            ToolbarItem(placement: .topBarTrailing) {
                if selectedTab == 0 {
                    Button { showAddPhrase = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("표현 추가")
                } else {
                    vocabularyButtons
                }
            }
            }
        }
        .onChange(of: PhraseOpenRequest.shared.phraseID, initial: true) { _, id in
            guard let id else { return }
            PhraseOpenRequest.shared.phraseID = nil
            showsScenes = false
            practicing = store.allPhrases.first { $0.id == id }
        }
        .sheet(item: $practicing) { phrase in
            PhrasePracticeView(phrase: phrase)
        }
        .sheet(item: $editing) { phrase in
            AddPhraseView(editing: phrase)
        }
        .sheet(isPresented: $showAddPhrase) {
            AddPhraseView()
        }
        .sheet(isPresented: $showAddVocab) {
            AddVocabularyView()
                .environmentObject(vocabStore)
        }
        .sheet(item: $editingVocab) { word in
            AddVocabularyView(editing: word)
                .environmentObject(vocabStore)
        }
        .sheet(isPresented: $showFlashcard) {
            let words = vocabStore.unlearnedWords.isEmpty ? vocabStore.words : vocabStore.unlearnedWords
            FlashcardView(words: words)
                .environmentObject(vocabStore)
        }
        .sheet(isPresented: $showImport) {
            StudyNoteImportView()
                .environmentObject(store)
                .environmentObject(vocabStore)
        }
        .sheet(isPresented: $showDialog) {
            let words = vocabStore.words.filter { !$0.examples.isEmpty }
            VocabDialogView(words: words)
                .environmentObject(vocabStore)
        }
    }

    /// 단어장의 단추 셋: 예문 대화 · 플래시카드 · 단어 추가
    private var vocabularyButtons: some View {
        HStack(spacing: 4) {
            Button {
                if !vocabStore.words.isEmpty { showDialog = true }
            } label: {
                Image(systemName: "text.bubble")
            }
            .accessibilityLabel("예문 대화")
            Button {
                let words = vocabStore.unlearnedWords.isEmpty ? vocabStore.words : vocabStore.unlearnedWords
                if !words.isEmpty { showFlashcard = true }
            } label: {
                Image(systemName: "rectangle.on.rectangle")
            }
            .accessibilityLabel("플래시카드")
            Button { showAddVocab = true } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("단어 추가")
        }
    }

    private var vocabularyContent: some View {
        VocabularyView(
            onAdd: { showAddVocab = true },
            onEdit: { editingVocab = $0 }
        )
    }

    // MARK: 새 디자인 (표현 / 내가 만든 장면)

    private var timetableBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("내 표현")
                        .scaledFont(size: 24, weight: .heavy)
                        .foregroundColor(Brand.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    if !showsScenes {
                        Button { showAddPhrase = true } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(Brand.nila)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("표현 추가")
                    }
                }
                .frame(minHeight: 44)
                HStack(spacing: 0) {
                    segment(Text("표현"), isOn: !showsScenes) { showsScenes = false }
                    segment(Text("내가 만든 장면"), isOn: showsScenes) { showsScenes = true }
                }
                .fixedSize(horizontal: false, vertical: true)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Brand.ink, lineWidth: 1.5))
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 10)

            // 옆으로 돌리기: 두 칸을 오갈 때 내용이 그 칸이 있는 쪽에서 들어온다
            VStack(alignment: .leading, spacing: 0) {
                if showsScenes {
                    MyScenesView()
                } else {
                    Button { showVocab = true } label: {
                        LineRow(title: Text("단어장"), subtitle: Text("\(vocabStore.words.count)개"))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                    .accessibilityElement(children: .combine)
                    Rectangle().fill(Brand.line).frame(height: 1).padding(.horizontal, 20)
                    phrasesContent
                }
            }
            .leeoPan(showsScenes ? 1 : 0)
        }
        .background(Brand.sheet)
    }

    /// 두 칸 가운데 하나. 고른 칸은 먹색 바탕이다.
    private func segment(_ title: Text, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            title
                .scaledFont(size: 17, weight: .bold)
                .foregroundColor(isOn ? Brand.sheet : Brand.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                .background(isOn ? Brand.ink : Brand.sheet)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: Phrases tab content

    private var phrasesContent: some View {
        Group {
            if store.phrases.isEmpty {
                emptyState
            } else {
                List {
                    Group {
                        ForEach(store.phrases) { phrase in
                            PhraseRow(
                                phrase: phrase,
                                isSpeaking: speech.isSpeaking,
                                onPlay: { speech.speak(phrase.indonesian) },
                                onPractice: { practicing = phrase },
                                onEdit: { editing = phrase }
                            )
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    store.delete(id: phrase.id)
                                } label: {
                                    Label("삭제", systemImage: "trash")
                                }
                                Button {
                                    editing = phrase
                                } label: {
                                    Label("수정", systemImage: "pencil")
                                }
                                .tint(Brand.nila)
                            }
                        }
                    }
                    .listRowBackground(newDesign ? Brand.sheet : Brand.card)
                }
                .scrollContentBackground(.hidden)
                .background(newDesign ? Brand.sheet : Brand.paper)
                .phraseListStyle(flat: newDesign)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "bookmark")
                .font(.system(size: 44))
                .foregroundColor(Brand.sub)
            Text("아직 저장한 표현이 없어요")
                .font(.headline)
            Text("스몰토크 중 새로 배운 표현을\n+ 버튼으로 바로 기록해보세요")
                .font(.body)
                .foregroundColor(Brand.sub)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(newDesign ? Brand.sheet : Brand.paper)
    }
}

private extension View {
    /// 새 디자인은 카드 없이 줄로 가른 목록, 지금 화면은 묶음 카드 목록
    @ViewBuilder
    func phraseListStyle(flat: Bool) -> some View {
        if flat { listStyle(.plain) } else { listStyle(.insetGrouped) }
    }
}

private struct PhraseRow: View {
    let phrase: MyPhrase
    let isSpeaking: Bool
    let onPlay: () -> Void
    let onPractice: () -> Void
    let onEdit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(phrase.indonesian.bidiIsolated)
                            .scaledFont(size: 17, weight: .semibold)
                        PolarityChip(polarity: phrase.polarity)
                    }
                    Text(phrase.korean.bidiIsolated)
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                }
                Spacer()
                Button(action: onPlay) {
                    Image(systemName: isSpeaking ? "speaker.wave.2.fill" : "play.circle.fill")
                        .scaledFont(size: 24)
                        .foregroundColor(Brand.nila)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("듣기")
            }
            if !phrase.context.isEmpty {
                Text(phrase.context.bidiIsolated)
                    .scaledFont(size: 17)
                    .foregroundColor(Brand.sub)
                    .padding(.top, 2)
            }
            HStack(spacing: 8) {
                Button(action: onPractice) {
                    HStack(spacing: 6) {
                        Image(systemName: "mic.fill")
                        Text("따라말하기")
                    }
                    .scaledFont(size: 17, weight: .medium)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Brand.nila.opacity(0.12))
                    .foregroundColor(Brand.nila)
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
                Button(action: onEdit) {
                    HStack(spacing: 6) {
                        Image(systemName: "pencil")
                        Text("수정")
                    }
                    .scaledFont(size: 17, weight: .medium)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.gray.opacity(0.12))
                    .foregroundColor(Brand.ink)
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .padding(.vertical, 4)
    }
}

struct PolarityChip: View {
    let polarity: Polarity

    var body: some View {
        if polarity != .neutral {
            HStack(spacing: 2) {
                Text(verbatim: polarity == .positive ? "+" : "−")
                    .scaledFont(size: 11, weight: .black)
                    .accessibilityHidden(true)
                Text(polarity == .positive ? LocalizedStringKey("긍정") : LocalizedStringKey("부정"))
                    .scaledFont(size: 17, weight: .bold)
            }
            .foregroundColor(Brand.sub)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(Brand.chip)
            )
        }
    }
}

struct PhrasePracticeView: View {
    let phrase: MyPhrase
    @EnvironmentObject var store: PhraseStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var speech = SpeechManager()
    @State private var score: Double?
    @State private var permissionAsked = false
    @State private var didCount = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Text(phrase.indonesian.bidiIsolated)
                        .scaledFont(size: 22, weight: .bold)
                        .multilineTextAlignment(.center)
                    Text(phrase.korean.bidiIsolated)
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 16)

                Button(action: { speech.speak(phrase.indonesian) }) {
                    Label("듣기", systemImage: "speaker.wave.2.fill")
                        .scaledFont(size: 17, weight: .medium)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Brand.nila.opacity(0.12))
                        .foregroundColor(Brand.nila)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)

                Spacer()

                if !speech.recognizedText.isEmpty {
                    VStack(spacing: 6) {
                        Text("내 발음")
                            .font(.body)
                            .foregroundColor(Brand.sub)
                        Text(speech.recognizedText)
                            .scaledFont(size: 17)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }

                if let score {
                    scoreBadge(score: score)
                }

                Button(action: toggleListen) {
                    ZStack {
                        Circle()
                            .fill(speech.isListening ? Brand.badFill : Brand.orange)
                            .frame(width: 76, height: 76)
                        Image(systemName: speech.isListening ? "stop.fill" : "mic.fill")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(speech.isListening ? .white : Brand.onOrange)
                    }
                }
                .buttonStyle(.plain)
                .disabled(!speech.permissionGranted && permissionAsked)
                .accessibilityLabel(speech.isListening ? LocalizedStringKey("멈추기") : LocalizedStringKey("따라 말하기"))

                Text(speech.isListening ? LocalizedStringKey("듣는 중…") : LocalizedStringKey("버튼을 눌러 따라 말해보세요"))
                    .font(.body)
                    .foregroundColor(Brand.sub)
                    .padding(.bottom, 24)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .navigationTitle("연습")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기", systemImage: "xmark") { dismiss() }
                }
            }
            .task {
                if !permissionAsked {
                    permissionAsked = true
                    await speech.requestPermissions()
                }
            }
        }
    }

    private func toggleListen() {
        if speech.isListening {
            speech.stopListening()
            evaluate()
            return
        }
        score = nil
        do {
            try speech.startListening { [self] in
                Task { @MainActor in
                    self.evaluate()
                }
            }
        } catch {
            print("Listen start failed: \(error)")
        }
    }

    private func evaluate() {
        guard !speech.recognizedText.isEmpty else { return }
        let s = SpeechManager.similarityScore(
            spoken: speech.recognizedText,
            target: phrase.indonesian
        )
        score = s
        if !didCount && s >= 0.5 {
            didCount = true
            store.incrementStudyCount(id: phrase.id)
        }
    }

    private func scoreBadge(score: Double) -> some View {
        let percent = Int((score * 100).rounded())
        let (label, color): (LocalizedStringKey, Color) = {

            switch percent {
            case 80...: return ("아주 좋아요!", Brand.good)
            case 50..<80: return ("좋아요", Brand.nila)
            case 20..<50: return ("조금만 더", Brand.sub)
            default: return ("다시 해볼까요?", Brand.bad)
            }
        }()
        return HStack(spacing: 8) {
            Text("\(percent)%")
                .scaledFont(size: 18, weight: .bold)
            Text(label)
                .scaledFont(size: 17, weight: .medium)
        }
        .foregroundColor(color)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(color.opacity(0.12))
        .cornerRadius(10)
    }
}
