import Foundation

/// 붙여 넣은 학습 노트를 단어장과 내 표현으로 바꾼다.
///
/// 형식 (한 줄에 하나, 빈 줄은 무시, 칸은 `|` 로 나눈다):
/// ```
/// W: take ~ off my plate | (일을) 덜어주다 | AI did take some things off my plate. | AI 가 일을 덜어 주긴 했다.
/// P: I want to write down why. | 왜 그런지 적어 두고 싶다. | 도입에서 글의 목적을 한 줄로
/// ```
/// - `W:` 는 단어 — 단어 | 뜻 | 예문 | 예문 뜻. 예문부터는 없어도 된다. `단어:` `Word:` 도 된다.
/// - `P:` 는 표현 — 문장 | 뜻 | 언제 쓰는지. 쓰임은 없어도 된다. `표현:` `구절:` `Phrase:` 도 된다.
/// - 앞의 번호(`1.`), 글머리(`-`), 굵게(`**W:**`) 는 지운다.
/// - 같은 노트 안에서 겹치거나 이미 가지고 있는 것은 건너뛴다. (같은 노트를 다시 붙여도 안전하다)
enum StudyNoteImporter {

    enum Kind { case word, phrase }

    struct Item: Identifiable, Equatable {
        let id = UUID()
        let kind: Kind
        var text: String
        var meaning: String
        /// 단어는 예문, 표현은 언제 쓰는지
        var extra: String = ""
        /// 단어 예문의 뜻
        var extraMeaning: String = ""
    }

    struct Issue: Identifiable, Equatable {
        let id = UUID()
        let lineNumber: Int
        let raw: String
        let message: String
    }

    struct Result {
        var items: [Item] = []
        var issues: [Issue] = []
        var duplicateCount = 0
        var words: [Item] { items.filter { $0.kind == .word } }
        var phrases: [Item] { items.filter { $0.kind == .phrase } }
    }

    // MARK: - Parse

    /// existingWords · existingPhrases: 이미 가지고 있는 것 (건너뛴다)
    static func parse(_ input: String, existingWords: [String] = [], existingPhrases: [String] = []) -> Result {
        var result = Result()
        var seenWords = Set(existingWords.map(key))
        var seenPhrases = Set(existingPhrases.map(key))
        let rawLines = input
            .replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: "\n")

        for (i, raw) in rawLines.enumerated() {
            let line = clean(raw)
            if line.isEmpty || line.hasPrefix("```") { continue }

            guard let (kind, rest) = label(line) else {
                result.issues.append(Issue(lineNumber: i + 1, raw: raw,
                                           message: String(localized: "단어인지 표현인지 알 수 없어요. W: 또는 P: 로 시작해 주세요.")))
                continue
            }
            let fields = rest.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
            let text = fields[0]
            let meaning = fields.count > 1 ? fields[1] : ""
            guard !text.isEmpty, !meaning.isEmpty else {
                result.issues.append(Issue(lineNumber: i + 1, raw: raw,
                                           message: String(localized: "뜻이 비어 있어요. \"문장 | 뜻\" 처럼 써 주세요.")))
                continue
            }

            let isNew = kind == .word ? seenWords.insert(key(text)).inserted : seenPhrases.insert(key(text)).inserted
            guard isNew else {
                result.duplicateCount += 1
                continue
            }
            result.items.append(Item(kind: kind, text: text, meaning: meaning,
                                     extra: fields.count > 2 ? fields[2] : "",
                                     extraMeaning: fields.count > 3 ? fields[3] : ""))
        }
        return result
    }

    private static func key(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespaces).lowercased()
    }

    private static let labels: [(String, Kind)] = [
        ("W", .word), ("Word", .word), ("word", .word), ("단어", .word), ("어휘", .word),
        ("P", .phrase), ("Phrase", .phrase), ("phrase", .phrase), ("표현", .phrase), ("구절", .phrase), ("문장", .phrase)
    ]

    /// 줄 앞의 "W:" 같은 표시를 떼어 낸다
    private static func label(_ line: String) -> (Kind, String)? {
        for (name, kind) in labels {
            for sep in [":", "："] where line.hasPrefix(name + sep) {
                return (kind, String(line.dropFirst(name.count + 1)).trimmingCharacters(in: .whitespaces))
            }
        }
        return nil
    }

    /// 번호·글머리·마크다운 굵게·스마트 따옴표를 정리
    private static func clean(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespaces)
        s = s.replacingOccurrences(of: "**", with: "")
        s = s.replacingOccurrences(of: "\u{201C}", with: "\"").replacingOccurrences(of: "\u{201D}", with: "\"")
        s = s.replacingOccurrences(of: "\u{2018}", with: "'").replacingOccurrences(of: "\u{2019}", with: "'")
        for bullet in ["- ", "* ", "• ", "· "] where s.hasPrefix(bullet) {
            s = String(s.dropFirst(bullet.count))
        }
        if let range = s.range(of: #"^\d+[.)]\s+"#, options: .regularExpression) {
            s.removeSubrange(range)
        }
        return s.trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Save

    /// 단어는 단어장에, 표현은 내 표현(숙어)에 넣는다. 붙여 넣은 순서가 목록에서도 그대로 보이게 뒤에서부터 넣는다.
    /// 한꺼번에 들어오는 표현은 키보드에 올리지 않는다 — 키보드가 공부용 문장으로 덮이지 않게.
    @MainActor
    static func save(_ result: Result, vocabStore: VocabularyStore, phraseStore: PhraseStore) {
        let base = Date()
        for (i, item) in result.items.enumerated().reversed() {
            let createdAt = base.addingTimeInterval(-Double(i) * 0.001)
            switch item.kind {
            case .word:
                vocabStore.add(VocabWord(
                    indonesian: item.text,
                    korean: item.meaning,
                    examples: item.extra.isEmpty ? [] : [VocabExample(item.extra, item.extraMeaning)],
                    createdAt: createdAt
                ))
            case .phrase:
                phraseStore.add(MyPhrase(
                    indonesian: item.text,
                    korean: item.meaning,
                    context: item.extra,
                    inKeyboard: false,
                    createdAt: createdAt
                ))
            }
        }
    }

    // MARK: - Prompt

    /// ChatGPT 같은 AI 에 붙여 넣으면 이 형식으로 노트를 만들어 주는 요청문.
    /// topic 이 비어 있으면 요청문 아래에 공부할 글을 붙여 쓰는 꼴이 된다.
    static func prompt(topic: String, language: AppLanguage = AppLanguage.learning) -> String {
        func name(_ l: AppLanguage) -> String {
            Locale(identifier: "en").localizedString(forLanguageCode: l.rawValue == "zh-Hans" ? "zh" : l.rawValue) ?? l.endonym
        }
        let learning = name(language)
        let native = name(AppLanguage.native)
        let subject = topic.trimmingCharacters(in: .whitespacesAndNewlines)
        let task = subject.isEmpty
            ? "Pick the words and key phrases I need to know to write the text at the bottom myself. Use only expressions that actually appear in it."
            : "Pick the words and key phrases I need to know to write or talk about this topic: \(subject)"
        return """
        I am learning \(learning). My native language is \(native).
        \(task)
        Give me 15 to 20 words (W) and 10 to 15 phrases (P). A phrase is a full sentence or a reusable sentence frame.
        Output plain text only, exactly in this format, one item per line, nothing else. No tables, no headings, no numbering.

        W: <word or expression in \(learning)> | <meaning in \(native)> | <short example sentence in \(learning)> | <example meaning in \(native)>
        P: <sentence in \(learning)> | <meaning in \(native)> | <when to use it, in \(native)>
        \(subject.isEmpty ? "\nText:\n" : "")
        """
    }
}
