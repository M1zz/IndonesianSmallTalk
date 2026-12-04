import SwiftUI

/// 학습 노트 가져오기: 붙여 넣은 단어 · 표현을 미리 보고 단어장과 내 표현에 넣는다. (형식은 StudyNoteImporter)
/// 화면은 한 번에 한 가지만 보인다 — 비어 있으면 붙여 넣는 칸과 요청문, 붙여 넣으면 미리 보기.
struct StudyNoteImportView: View {
    @EnvironmentObject var phraseStore: PhraseStore
    @EnvironmentObject var vocabStore: VocabularyStore
    @Environment(\.dismiss) private var dismiss

    @State private var input = ""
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
                Group {
                    if input.isEmpty {
                        emptySections
                    } else {
                        previewSection(result)
                    }
                }
                .listRowBackground(Brand.card)
            }
            .scrollContentBackground(.hidden)
            .background(Brand.paper)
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

    // MARK: - Empty

    @ViewBuilder
    private var emptySections: some View {
        Section {
            Button {
                if let s = UIPasteboard.general.string { input = s }
            } label: {
                Label(String(localized: "붙여넣기"), systemImage: "doc.on.clipboard")
                    .scaledFont(size: 17, weight: .semibold)
            }
        } footer: {
            Text("W: 단어 | 뜻 | 예문\nP: 문장 | 뜻 | 언제 쓰는지")
                .scaledFont(size: 15)
        }

        Section {
            Button {
                UIPasteboard.general.string = StudyNoteImporter.prompt()
                copiedPrompt = true
            } label: {
                Label(copiedPrompt ? String(localized: "복사했어요") : String(localized: "AI 요청문 복사"),
                      systemImage: copiedPrompt ? "checkmark" : "doc.on.doc")
                    .scaledFont(size: 17)
            }
        } header: {
            Text("정리한 노트가 없나요?")
        } footer: {
            Text("요청문을 ChatGPT 같은 AI 에 붙여 넣고 그 아래에 공부할 글을 붙이세요. 받은 답을 여기에 붙여 넣으면 돼요.")
                .scaledFont(size: 15)
        }
    }

    // MARK: - Preview

    @ViewBuilder
    private func previewSection(_ result: StudyNoteImporter.Result) -> some View {
        Section {
            if result.items.isEmpty {
                Text("읽을 수 있는 줄이 아직 없어요.")
                    .scaledFont(size: 16)
                    .foregroundColor(Brand.sub)
            }
            ForEach(result.items) { previewRow($0) }
            ForEach(result.issues) { issue in
                VStack(alignment: .leading, spacing: 4) {
                    Label(String(localized: "\(issue.lineNumber)번째 줄", locale: .app), systemImage: "exclamationmark.triangle.fill")
                        .scaledFont(size: 14, weight: .bold)
                        .foregroundColor(Brand.orangeText)
                    Text(verbatim: issue.raw.trimmingCharacters(in: .whitespaces))
                        .scaledFont(size: 15)
                        .lineLimit(2)
                    Text(issue.message)
                        .scaledFont(size: 14)
                        .foregroundColor(Brand.sub)
                }
            }
        } header: {
            HStack {
                Text(verbatim: "\(String(localized: "단어장")) \(result.words.count) · \(String(localized: "숙어")) \(result.phrases.count)")
                Spacer()
                Button(role: .destructive) { input = "" } label: { Text("지우기") }
            }
            .scaledFont(size: 14)
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if result.duplicateCount > 0 {
                    Text("이미 있는 것은 건너뛰어요 (\(result.duplicateCount))")
                }
                if !result.issues.isEmpty {
                    Text("문제가 있는 \(result.issues.count)줄은 빼고 저장돼요.")
                }
            }
            .scaledFont(size: 14)
        }
    }

    private func previewRow(_ item: StudyNoteImporter.Item) -> some View {
        let isWord = item.kind == .word
        return HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: isWord ? "character.book.closed" : "text.quote")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(isWord ? Brand.nila : Brand.nila)
                .frame(width: 24)
                .accessibilityLabel(isWord ? Text("단어장") : Text("숙어"))
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: item.text.bidiIsolated)
                    .scaledFont(size: 17, weight: .medium)
                Text(verbatim: item.meaning.bidiIsolated)
                    .scaledFont(size: 15)
                    .foregroundColor(Brand.sub)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
