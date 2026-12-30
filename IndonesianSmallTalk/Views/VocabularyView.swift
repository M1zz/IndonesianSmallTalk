import LeeoKit
import SwiftUI

// MARK: - Vocabulary List

struct VocabularyView: View {
    @EnvironmentObject var store: VocabularyStore
    @StateObject private var speech = SpeechManager()
    let onAdd: () -> Void
    let onEdit: (VocabWord) -> Void

    @State private var unlearnedOnly = false
    @State private var speakingId: UUID?

    private var displayed: [VocabWord] {
        unlearnedOnly ? store.unlearnedWords : store.words
    }

    var body: some View {
        if store.words.isEmpty {
            emptyState
        } else {
            List {
                Group {
                    Section {
                        Toggle(isOn: $unlearnedOnly) {
                            Label("미학습만 보기", systemImage: "graduationcap.fill")
                                .scaledFont(size: 17)
                        }
                        .tint(Brand.nila)
                    }

                    Section {
                        if displayed.isEmpty {
                            Text("모든 단어를 학습 완료했어요 🎉")
                                .scaledFont(size: 17)
                                .foregroundColor(Brand.sub)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(displayed) { word in
                                WordRow(
                                    word: word,
                                    isSpeakingThis: speakingId == word.id && speech.isSpeaking,
                                    onToggle: {
                                        withAnimation(.spring(response: 0.3)) {
                                            store.toggleLearned(id: word.id)
                                        }
                                    },
                                    onSpeak: { speakWord(word) }
                                )
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        store.delete(id: word.id)
                                    } label: {
                                        Label("삭제", systemImage: "trash")
                                    }
                                    Button { onEdit(word) } label: {
                                        Label("수정", systemImage: "pencil")
                                    }
                                    .tint(Brand.nila)
                                }
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    Button {
                                        withAnimation(.spring(response: 0.3)) {
                                            store.toggleLearned(id: word.id)
                                        }
                                    } label: {
                                        Label(word.isLearned ? LocalizedStringKey("미학습") : LocalizedStringKey("완료"),
                                              systemImage: word.isLearned ? "minus.circle" : "checkmark.circle")
                                    }
                                    .tint(word.isLearned ? Brand.orangeText : Brand.good)
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text("전체 \(store.words.count)개").leeoRolling(store.words.count)
                            Spacer()
                            Text("완료 \(store.learnedWords.count)개").leeoRolling(store.learnedWords.count)
                        }
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                    }
                }
                .listRowBackground(Brand.card)
            }
            .scrollContentBackground(.hidden)
            .background(Brand.paper)
            .listStyle(.insetGrouped)
            .onDisappear { speech.stopSpeaking() }
        }
    }

    private func speakWord(_ word: VocabWord) {
        speakingId = word.id
        speech.speak(word.indonesian) {
            Task { @MainActor in
                if speakingId == word.id { speakingId = nil }
            }
        }
        store.incrementStudy(id: word.id)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "character.book.closed.fill")
                .font(.system(size: 48))
                .foregroundColor(Brand.sub)
            Text("아직 단어가 없어요")
                .font(.headline)
            Text("\(AppLanguage.learning.localizedName) 단어를 + 로 직접 추가해서\n플래시카드로 학습해 보세요")
                .font(.body)
                .foregroundColor(Brand.sub)
                .multilineTextAlignment(.center)
            Button(action: onAdd) {
                Label("단어 추가하기", systemImage: "plus.circle.fill")
                    .scaledFont(size: 17, weight: .semibold)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Brand.nila.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundColor(Brand.nila)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Brand.paper)
    }
}

// MARK: - Word Row

struct WordRow: View {
    let word: VocabWord
    var isSpeakingThis: Bool = false
    let onToggle: () -> Void
    var onSpeak: (() -> Void)? = nil

    private var wordTitle: some View {
        Text(word.indonesian.bidiIsolated)
            .scaledFont(size: 17, weight: .semibold)
            .foregroundColor(word.isLearned ? .secondary : .primary)
            .strikethrough(word.isLearned)
            .singleLine()
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: word.isLearned ? "checkmark.circle.fill" : "circle")
                    .scaledFont(size: 22)
                    .foregroundColor(word.isLearned ? Brand.good : Brand.sub)
                    .animation(.spring(response: 0.3), value: word.isLearned)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(word.isLearned ? LocalizedStringKey("미학습으로 표시") : LocalizedStringKey("학습 완료로 표시"))

            VStack(alignment: .leading, spacing: 4) {
                // 글자가 커져 단어와 표시가 한 줄에 안 들어가면 표시를 아랫줄로 내린다.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) {
                        wordTitle
                        TierBadge(tier: word.tier)
                        CategoryBadge(category: word.category)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        wordTitle
                        HStack(spacing: 6) {
                            TierBadge(tier: word.tier)
                            CategoryBadge(category: word.category)
                        }
                    }
                }
                if !word.romanization.isEmpty {
                    Text(word.romanization.bidiIsolated)
                        .scaledFont(size: 17, design: .serif)
                        .italic()
                        .foregroundColor(Brand.sub)
                        .singleLine()
                }
                Text(word.korean.bidiIsolated)
                    .scaledFont(size: 17)
                    .foregroundColor(Brand.sub)
                    .singleLine()
                HStack(spacing: 8) {
                    if !word.examples.isEmpty {
                        Label("\(word.examples.count)", systemImage: "text.bubble")
                            .scaledFont(size: 17, weight: .medium)
                            .foregroundColor(Brand.sub)
                    }
                    if !word.notes.isEmpty {
                        Image(systemName: "note.text")
                            .scaledFont(size: 10)
                            .foregroundColor(Brand.sub)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                if let onSpeak {
                    Button(action: onSpeak) {
                        Image(systemName: isSpeakingThis ? "speaker.wave.2.fill" : "speaker.wave.2")
                            .font(.system(size: 18))
                            .foregroundColor(isSpeakingThis ? Brand.nila : Brand.nila.opacity(0.7))
                            .symbolEffect(.bounce, value: isSpeakingThis)
                            .frame(width: 32, height: 32)
                            .background(
                                Circle().fill(Brand.nila.opacity(isSpeakingThis ? 0.18 : 0.10))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("듣기")
                }
                if word.studyCount > 0 {
                    Text("\(word.studyCount)회")
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Category Badge

struct CategoryBadge: View {
    let category: String

    /// 갈래는 이름으로 가른다. 색은 뜻(쪽빛 = 듣기, 주황 = 내 말)에만 쓴다.
    static func color(for category: String) -> Color { Brand.sub }

    var body: some View {
        let c = Self.color(for: category)
        // 저장은 한국어 키, 화면에는 화면 언어 이름으로
        Text(VocabWord.categoryName(category))
            .scaledFont(size: 17, weight: .bold)
            .foregroundColor(c)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(Brand.chip, in: RoundedRectangle(cornerRadius: 4))
    }
}

// MARK: - Formality Badge (F/N/C/S)

struct FormalityBadge: View {
    let level: FormalityLevel

    static func color(for level: FormalityLevel) -> Color {
        switch level {
        // 어두운 화면에서는 바탕에 묻히지 않게 한 톤 밝게
        case .formal:  return Color(light: Color(red: 0.12, green: 0.23, blue: 0.37), dark: Color(red: 0.33, green: 0.48, blue: 0.72)) // 깊은 남색
        case .neutral: return Color(light: Color(red: 0.36, green: 0.42, blue: 0.24), dark: Color(red: 0.50, green: 0.58, blue: 0.33)) // 올리브
        case .casual:  return Color(light: Color(red: 0.72, green: 0.36, blue: 0.18), dark: Color(red: 0.80, green: 0.44, blue: 0.24)) // 테라코타
        case .slang:   return Color(light: Color(red: 0.55, green: 0.16, blue: 0.09), dark: Color(red: 0.76, green: 0.30, blue: 0.22)) // 적토
        }
    }

    var body: some View {
        let c = Self.color(for: level)
        Text(level.rawValue)
            .font(.system(.body, design: .monospaced, weight: .bold))
            .foregroundColor(.white)
            .frame(width: 16, height: 16)
            .background(Circle().fill(c))
            .accessibilityLabel(Text(level.label))
    }
}

// MARK: - Tier Badge

struct TierBadge: View {
    let tier: Int

    private var label: String {
        switch tier {
        case 1: return String(localized: "필수")
        case 2: return String(localized: "편의")
        case 3: return String(localized: "심화")
        default: return "-"
        }
    }

    private var color: Color {
        switch tier {
        case 1: return Brand.bad
        case 2: return Brand.nila
        case 3: return .gray
        default: return .secondary
        }
    }

    var body: some View {
        Text(label)
            .scaledFont(size: 17, weight: .bold)
            .foregroundColor(color)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 4))
    }
}

// MARK: - Flashcard View

struct FlashcardView: View {
    let words: [VocabWord]
    @EnvironmentObject var store: VocabularyStore
    @StateObject private var speech = SpeechManager()
    @Environment(\.dismiss) private var dismiss

    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var knownCount = 0
    @State private var retryCount = 0
    @State private var showCompletion = false
    @AppStorage("flashcardAutoSpeak") private var autoSpeak = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var current: VocabWord? {
        guard currentIndex < words.count else { return nil }
        return words[currentIndex]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Brand.paper.ignoresSafeArea()

                if showCompletion {
                    completionView
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else if let word = current {
                    VStack(spacing: 0) {
                        progressBar.padding(.horizontal, 20).padding(.top, 12)

                        Spacer()

                        // Card with slide transition between words
                        ZStack {
                            cardFront(word: word)
                                .rotation3DEffect(
                                    .degrees(reduceMotion ? 0 : (isFlipped ? 90 : 0)),
                                    axis: (x: 0, y: 1, z: 0),
                                    perspective: 0.5
                                )
                                .opacity(isFlipped ? 0 : 1)

                            cardBack(word: word)
                                .rotation3DEffect(
                                    .degrees(reduceMotion ? 0 : (isFlipped ? 0 : -90)),
                                    axis: (x: 0, y: 1, z: 0),
                                    perspective: 0.5
                                )
                                .opacity(isFlipped ? 1 : 0)
                        }
                        .animation(.spring(response: 0.42, dampingFraction: 0.8), value: isFlipped)
                        .padding(.horizontal, 24)
                        .id(currentIndex)
                        .transition(.motion(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        )))
                        .onTapGesture {
                            withAnimation { isFlipped.toggle() }
                        }

                        Text(isFlipped ? LocalizedStringKey("알고 있나요?") : LocalizedStringKey("탭하면 뜻이 나와요"))
                            .scaledFont(size: 17)
                            .foregroundColor(Brand.sub)
                            .padding(.top, 16)

                        Spacer()

                        // Buttons — appear after flip
                        actionButtons(word: word)
                            .opacity(isFlipped ? 1 : 0)
                            .animation(.spring(response: 0.3), value: isFlipped)
                            .padding(.horizontal, 32)
                            .padding(.bottom, 40)
                    }
                }
            }
            .navigationTitle("플래시카드")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        autoSpeak.toggle()
                        if !autoSpeak { speech.stopSpeaking() }
                    } label: {
                        Image(systemName: autoSpeak ? "speaker.wave.2.fill" : "speaker.slash.fill")
                            .foregroundColor(autoSpeak ? Brand.nila : Brand.sub)
                    }
                    .accessibilityLabel(autoSpeak ? LocalizedStringKey("자동 발음 끄기") : LocalizedStringKey("자동 발음 켜기"))
                }
            }
            .onAppear {
                if autoSpeak, let first = current {
                    speakWord(first)
                }
            }
            .onDisappear { speech.stopSpeaking() }
        }
    }

    private func speakWord(_ word: VocabWord) {
        speech.speak(word.indonesian)
    }

    private func speakExample(_ ex: VocabExample) {
        speech.speak(ex.indonesian)
    }

    // MARK: Progress

    private var progressBar: some View {
        VStack(spacing: 6) {
            HStack {
                Text("\(min(currentIndex + 1, words.count)) / \(words.count)")
                    .scaledFont(size: 17, weight: .medium)
                    .foregroundColor(Brand.sub)
                    .leeoRolling(currentIndex)
                Spacer()
                HStack(spacing: 10) {
                    Label("\(knownCount)", systemImage: "checkmark.circle.fill")
                        .scaledFont(size: 17, weight: .medium)
                        .foregroundColor(Brand.good)
                    Label("\(retryCount)", systemImage: "arrow.clockwise")
                        .scaledFont(size: 17, weight: .medium)
                        .foregroundColor(Brand.orangeText)
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Brand.chip).frame(height: 5)
                    Capsule()
                        .fill(LinearGradient(colors: [Brand.nilaFill, Brand.deep], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * CGFloat(currentIndex) / CGFloat(max(words.count, 1)), height: 5)
                        .animation(.spring(response: 0.4), value: currentIndex)
                }
            }
            .frame(height: 5)
        }
    }

    // MARK: Card Faces

    private func cardFront(word: VocabWord) -> some View {
        VStack(spacing: 16) {
            CategoryBadge(category: word.category)
                .scaleEffect(1.2)
            Text(word.indonesian.bidiIsolated)
                .scaledFont(size: 30, weight: .bold)
                .multilineTextAlignment(.center)
                .accessibleTap(hint: "탭해서 뒤집기") { withAnimation { isFlipped.toggle() } }
            if !word.romanization.isEmpty {
                Text(word.romanization.bidiIsolated)
                    .scaledFont(size: 17, design: .serif)
                    .italic()
                    .foregroundColor(Brand.sub)
            }

            // 발음 듣기 버튼 — 카드 탭(뒤집기)와 충돌 안 나게 별도 버튼
            Button {
                speakWord(word)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: speech.isSpeaking ? "speaker.wave.2.fill" : "speaker.wave.2.fill")
                        .symbolEffect(.bounce, value: speech.isSpeaking)
                    Text("듣기")
                        .scaledFont(size: 17, weight: .semibold)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Brand.nilaFill, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 220)
        .padding(28)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Brand.card)
                .shadow(color: .black.opacity(0.08), radius: 14, x: 0, y: 5)
        )
    }

    private func cardBack(word: VocabWord) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "checkmark.seal.fill")
                    .scaledFont(size: 22)
                    .foregroundColor(Brand.nila.opacity(0.4))
                    .accessibilityHidden(true)
                Text(word.korean.bidiIsolated)
                    .scaledFont(size: 26, weight: .bold)
                    .multilineTextAlignment(.center)
                    .accessibleTap(hint: "탭해서 뒤집기") { withAnimation { isFlipped.toggle() } }
                Text(word.indonesian.bidiIsolated)
                    .scaledFont(size: 17, weight: .medium)
                    .foregroundColor(Brand.sub)
                    .multilineTextAlignment(.center)
                if !word.notes.isEmpty {
                    Text(word.notes)
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 4)
                }

                if !word.examples.isEmpty {
                    Divider().padding(.vertical, 2)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("예문")
                            .scaledFont(size: 17, weight: .bold)
                            .foregroundColor(Brand.nila)
                        ForEach(Array(word.examples.enumerated()), id: \.offset) { idx, ex in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(alignment: .top, spacing: 6) {
                                    Text("\(idx + 1).")
                                        .scaledFont(size: 17, weight: .semibold)
                                        .foregroundColor(Brand.nila.opacity(0.6))
                                    Text(ex.indonesian.bidiIsolated)
                                        .scaledFont(size: 17, weight: .semibold)
                                        .foregroundColor(Brand.ink)
                                        .multilineTextAlignment(.leading)
                                    if let level = ex.level {
                                        FormalityBadge(level: level)
                                    }
                                    Spacer(minLength: 4)
                                    Button {
                                        speakExample(ex)
                                    } label: {
                                        Image(systemName: "speaker.wave.2.fill")
                                            .font(.system(size: 13))
                                            .foregroundColor(Brand.nila)
                                            .frame(width: 26, height: 26)
                                            .background(Circle().fill(Brand.nila.opacity(0.12)))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("예문 듣기")
                                }
                                Text(ex.korean.bidiIsolated)
                                    .scaledFont(size: 17)
                                    .foregroundColor(Brand.sub)
                                    .padding(.leading, 18)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 2)
                }

                if word.studyCount > 0 {
                    Text("학습 \(word.studyCount)회")
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(24)
        }
        .frame(minHeight: 220, maxHeight: 380)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Brand.nila.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Brand.nila.opacity(0.18), lineWidth: 1.5)
                )
                .shadow(color: Brand.nila.opacity(0.08), radius: 14, x: 0, y: 5)
        )
    }

    // MARK: Action Buttons

    private func actionButtons(word: VocabWord) -> some View {
        HStack(spacing: 16) {
            Button {
                retryCount += 1
                advance(word: word, known: false)
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "arrow.clockwise")
                        .scaledFont(size: 22, weight: .semibold)
                    Text("다시")
                        .scaledFont(size: 17, weight: .semibold)
                }
                .foregroundColor(Brand.orangeText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Brand.orangeText.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Brand.orangeText.opacity(0.25), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            Button {
                knownCount += 1
                advance(word: word, known: true)
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: "checkmark")
                        .scaledFont(size: 22, weight: .semibold)
                    Text("알아요!")
                        .scaledFont(size: 17, weight: .semibold)
                }
                .foregroundColor(Brand.good)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Brand.good.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Brand.good.opacity(0.25), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Logic

    private func advance(word: VocabWord, known: Bool) {
        store.incrementStudy(id: word.id)
        if known && !word.isLearned {
            store.toggleLearned(id: word.id)
        }
        speech.stopSpeaking()
        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
            isFlipped = false
            if currentIndex + 1 >= words.count {
                showCompletion = true
            } else {
                currentIndex += 1
            }
        }
        // 다음 카드로 넘어갔으면 그 단어를 자동 발음
        if autoSpeak, !showCompletion, currentIndex < words.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                if let next = current { speakWord(next) }
            }
        }
    }

    // MARK: Completion

    private var completionView: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 10) {
                Text(verbatim: knownCount == words.count ? "🎉" : knownCount > words.count / 2 ? "⭐" : "💪")
                    .font(.system(size: 64))
                Text(knownCount == words.count ? LocalizedStringKey("완벽해요!") : LocalizedStringKey("잘했어요!"))
                    .scaledFont(size: 24, weight: .bold, design: .rounded)
                Text("총 \(words.count)개 중 \(knownCount)개를 알았어요")
                    .scaledFont(size: 17)
                    .foregroundColor(Brand.sub)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                FlashcardResultCard(icon: "checkmark.circle.fill",
                                    value: "\(knownCount)개",
                                    label: "알았어요",
                                    color: Brand.good)
                FlashcardResultCard(icon: "arrow.clockwise",
                                    value: "\(retryCount)개",
                                    label: "다시 학습",
                                    color: Brand.orangeText)
            }
            .padding(.horizontal, 28)

            Spacer()

            Button("닫기") { dismiss() }
                .scaledFont(size: 17, weight: .semibold)
                .foregroundColor(Brand.onOrange)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Brand.orange, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 28)
                .padding(.bottom, 40)
        }
    }
}

private struct FlashcardResultCard: View {
    let icon: String
    let value: LocalizedStringKey
    let label: LocalizedStringKey

    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 26))
                .foregroundColor(color)
            Text(value)
                .scaledFont(size: 22, weight: .bold, design: .rounded)
            Text(label)
                .scaledFont(size: 17)
                .foregroundColor(Brand.sub)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(Brand.card,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
