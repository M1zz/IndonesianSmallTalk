import SwiftUI

/// 학습 노트 가져오기: 붙여 넣은 단어 · 표현을 미리 보고 단어장과 내 표현에 넣는다. (형식은 StudyNoteImporter)
struct StudyNoteImportView: View {
    @EnvironmentObject var phraseStore: PhraseStore
    @EnvironmentObject var vocabStore: VocabularyStore
    @Environment(\.dismiss) private var dismiss

    @State private var input = ""
    @State private var topic = ""
    @State private var copiedPrompt = false

    private var parsed: StudyNoteImporter.Result {
        StudyNoteImporter.parse(input,
                                existingWords: vocabStore.words.map(\.text),
                                existingPhrases: phraseStore.phrases.map(\.text))
    }

    var body: some View {
        let result = parsed
        NavigationStack {
            Form {
                Section {
                    ZStack(alignment: .topLeading) {
                        if input.isEmpty {
                            Text("W: 단어 | 뜻 | 예문\nP: 문장 | 뜻 | 언제 쓰는지")
                                .scaledFont(size: 14, design: .monospaced)
                                .foregroundColor(Color(.placeholderText))
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $input)
                            .scaledFont(size: 14, design: .monospaced)
                            .frame(minHeight: 180)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    }
                    HStack {
                        Button {
                            if let s = UIPasteboard.general.string { input = s }
                        } label: { Label(String(localized: "붙여넣기"), systemImage: "doc.on.clipboard") }
                        Spacer()
                        if !input.isEmpty {
                            Button(role: .destructive) { input = "" } label: { Text("지우기") }
                        }
                    }
                    .buttonStyle(.borderless)
                    .scaledFont(size: 14, weight: .semibold)
                } header: {
                    Text("단어와 표현 붙여넣기")
                } footer: {
                    Text("한 줄에 하나씩 써 주세요. W: 는 단어, P: 는 표현이에요. 예문과 쓰임은 없어도 돼요.")
                }

                if !input.isEmpty { previewSection(result) }

                promptSection
            }
            .navigationTitle(Text("학습 노트 가져오기"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "취소")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "저장")) {
                        StudyNoteImporter.save(result, vocabStore: vocabStore, phraseStore: phraseStore)
                        dismiss()
                    }
                    .disabled(result.items.isEmpty)
                }
            }
        }
    }

    // MARK: - Preview

    @ViewBuilder
    private func previewSection(_ result: StudyNoteImporter.Result) -> some View {
        Section {
            if result.items.isEmpty {
                Text("읽을 수 있는 줄이 아직 없어요.")
                    .scaledFont(size: 13)
                    .foregroundColor(.secondary)
            }
            ForEach(result.items) { previewRow($0) }
            ForEach(result.issues) { issue in
                VStack(alignment: .leading, spacing: 3) {
                    Label(String(localized: "\(issue.lineNumber)번째 줄", locale: .app), systemImage: "exclamationmark.triangle.fill")
                        .scaledFont(size: 12, weight: .bold)
                        .foregroundColor(.orange)
                    Text(verbatim: issue.raw.trimmingCharacters(in: .whitespaces))
                        .scaledFont(size: 12, design: .monospaced)
                        .lineLimit(2)
                    Text(issue.message)
                        .scaledFont(size: 12)
                        .foregroundColor(.secondary)
                }
            }
        } header: {
            Text(verbatim: "\(String(localized: "단어장")) \(result.words.count) · \(String(localized: "숙어")) \(result.phrases.count)")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if !result.items.isEmpty {
                    Text("단어는 단어장에, 표현은 숙어에 들어가요.")
                }
                if result.duplicateCount > 0 {
                    Text("이미 있는 것은 건너뛰어요 (\(result.duplicateCount))")
                }
                if !result.issues.isEmpty {
                    Text("문제가 있는 \(result.issues.count)줄은 빼고 저장돼요.")
                }
            }
        }
    }

    private func previewRow(_ item: StudyNoteImporter.Item) -> some View {
        let isWord = item.kind == .word
        return HStack(alignment: .top, spacing: 10) {
            Image(systemName: isWord ? "character.book.closed" : "text.quote")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(isWord ? Brand.blue : .purple)
                .frame(width: 22, height: 20)
                .accessibilityLabel(isWord ? Text("단어장") : Text("숙어"))
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: item.text.bidiIsolated)
                    .scaledFont(size: 14, weight: .medium)
                Text(verbatim: item.meaning.bidiIsolated)
                    .scaledFont(size: 12)
                    .foregroundColor(.secondary)
                if !item.extra.isEmpty {
                    Text(verbatim: item.extra.bidiIsolated)
                        .scaledFont(size: 12)
                        .foregroundColor(Color(.tertiaryLabel))
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Prompt

    private var promptSection: some View {
        Section {
            TextField(String(localized: "주제 (예: 여행 계획 세우기)"), text: $topic)
                .onChange(of: topic) { _, _ in copiedPrompt = false }
            Button {
                UIPasteboard.general.string = StudyNoteImporter.prompt(topic: topic)
                copiedPrompt = true
            } label: {
                Label(copiedPrompt ? String(localized: "복사했어요") : String(localized: "AI 요청문 복사"),
                      systemImage: copiedPrompt ? "checkmark" : "doc.on.doc")
            }
        } header: {
            Text("정리한 노트가 없나요?")
        } footer: {
            Text("요청문을 ChatGPT 같은 AI 에 붙여 넣으면 이 형식으로 정리해 줘요. 주제를 비워 두면 요청문 아래에 공부할 글을 붙이면 돼요.")
        }
    }
}
