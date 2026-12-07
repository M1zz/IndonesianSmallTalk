import Foundation

// MARK: - Drive Line / Lesson

/// 퇴근길 모드에서 한 번에 읽어 주는 한 줄.
struct DriveLine: Hashable {
    enum Role { case listen, speak }   // listen = 상대 말 듣기, speak = 내가 말해 보기
    let role: Role
    let text: String       // 배우는 언어
    let meaning: String    // 화면 언어
}

/// 한 장면(시나리오 하나, 표현 묶음 하나). 장면이 바뀔 때 제목을 읽어 준다.
struct DriveLesson: Identifiable, Hashable {
    let id: String
    let title: String      // 화면 언어 제목 (읽어 주는 용)
    let lines: [DriveLine]
}

// MARK: - Source

/// 무엇을 들을지
enum DriveSource: String, CaseIterable, Identifiable {
    case review         // 복습 (기본): 잘 안 된 문장 · 연습해 본 대화 · 내 표현 · 단어장
    case conversations  // 스몰토크·하루 코스
    case situations     // 상황별 회화
    case phrases        // 내 표현
    case words          // 단어장

    var id: String { rawValue }

    var title: String {
        switch self {
        case .review: return String(localized: "복습")
        case .conversations: return String(localized: "스몰토크 대화")
        case .situations: return String(localized: "상황별 회화")
        case .phrases: return String(localized: "내 표현")
        case .words: return String(localized: "단어장")
        }
    }

    var icon: String {
        switch self {
        case .review: return "arrow.counterclockwise"
        case .conversations: return "bubble.left.and.bubble.right.fill"
        case .situations: return "map.fill"
        case .phrases: return "text.book.closed.fill"
        case .words: return "character.book.closed.fill"
        }
    }
}

// MARK: - Builder

/// 배우는 언어의 콘텐츠를 퇴근길용 장면 목록으로 만든다.
/// 저장소(내 표현·단어장)는 파일에서 바로 읽어서, 화면 없이(Siri·CarPlay) 시작해도 된다.
@MainActor
enum DriveContent {
    static let phraseChunk = 6
    static let wordChunk = 6

    /// 내 표현·단어장 읽는 곳. 앱이 뜨면 화면이 쓰는 저장소로 바꿔 끼운다(IndonesianSmallTalkApp).
    /// 화면 없이(Siri·CarPlay) 시작하면 파일에서 한 번 읽은 저장소를 쓴다.
    static var phrases: () -> [MyPhrase] = { fallbackPhrases.phrases }
    static var words: () -> [VocabWord] = { fallbackWords.words }
    private static let fallbackPhrases = PhraseStore.shared
    private static let fallbackWords = VocabularyStore()

    static func lessons(for source: DriveSource, language: AppLanguage = .learning) -> [DriveLesson] {
        switch source {
        case .conversations:
            let talk = ScenarioLibrary.smallTalk(for: language)
                + ScenarioLibrary.courses(for: language).flatMap { $0.stops.map(\.scenario) }
            return talk.map(lesson(from:))
        case .situations:
            // Pro 가 아니면 무료 분류(기본·일상 대화)만
            return ScenarioLibrary.situations(for: language)
                .filter { !MalmunPro.shared.isLocked($0) }
                .map(lesson(from:))
        case .phrases:
            return phraseLessons()
        case .words:
            return wordLessons()
        case .review:
            return review(language: language)
        }
    }

    /// 대화 하나 → 장면 하나. 갈림길에서는 긍정적인 답을 따라간다.
    static func lesson(from scenario: ConversationScenario) -> DriveLesson {
        var lines: [DriveLine] = []
        var node: ConversationNode? = scenario.root
        while let n = node {
            lines.append(DriveLine(role: n.speaker == .me ? .speak : .listen, text: n.text, meaning: n.meaning))
            node = n.children.first { $0.polarity == .positive } ?? n.children.first
        }
        return DriveLesson(id: scenario.key, title: scenario.titleKo, lines: lines)
    }

    private static func phraseLessons() -> [DriveLesson] {
        let phrases = phrases()
        return stride(from: 0, to: phrases.count, by: phraseChunk).map { start in
            let chunk = phrases[start..<min(start + phraseChunk, phrases.count)]
            return DriveLesson(
                id: "phrases-\(start)",
                title: String(localized: "내 표현"),
                lines: chunk.map { DriveLine(role: .speak, text: $0.text, meaning: $0.meaning) }
            )
        }
    }

    private static func wordLessons() -> [DriveLesson] {
        // 아직 못 외운 단어부터
        let words = words().sorted { !$0.isLearned && $1.isLearned }
        return stride(from: 0, to: words.count, by: wordChunk).map { start in
            let chunk = words[start..<min(start + wordChunk, words.count)]
            let lines = chunk.flatMap { w -> [DriveLine] in
                var l = [DriveLine(role: .speak, text: w.text, meaning: w.meaning)]
                if let ex = w.examples.first {
                    l.append(DriveLine(role: .speak, text: ex.indonesian, meaning: ex.korean))
                }
                return l
            }
            return DriveLesson(id: "words-\(start)", title: String(localized: "단어장"), lines: lines)
        }
    }

    // MARK: Review

    /// 복습: 지난번에 잘 안 된 문장 먼저, 그다음 연습해 본 대화 1 → 내 표현 1묶음 → 단어 1묶음 … 차례로.
    /// 처음 보는 내용은 넣지 않는다 — 퇴근길은 새로 배우는 자리가 아니라 배운 것을 굳히는 자리다.
    private static func review(language: AppLanguage) -> [DriveLesson] {
        let missed = DriveMissed.lines(for: language)
        let again = stride(from: 0, to: missed.count, by: phraseChunk).map { start in
            DriveLesson(id: "review-\(start)", title: String(localized: "다시 볼 문장"),
                        lines: Array(missed[start..<min(start + phraseChunk, missed.count)]))
        }
        let groups = [practiced(language: language), phraseLessons(), wordLessons()].filter { !$0.isEmpty }
        var out = again
        for i in 0..<(groups.map(\.count).max() ?? 0) {
            for g in groups where i < g.count { out.append(g[i]) }
        }
        return out
    }

    /// 한 번이라도 연습하거나 들어 본 대화. 본 지 오래된 것부터.
    private static func practiced(language: AppLanguage) -> [DriveLesson] {
        var lastSeen: [String: Date] = [:]
        for r in PracticeHistoryStore.shared.records(for: language) where !r.scenarioKey.isEmpty {
            lastSeen[r.scenarioKey] = max(lastSeen[r.scenarioKey] ?? .distantPast, r.date)
        }
        guard !lastSeen.isEmpty else { return [] }
        let all = ScenarioLibrary.smallTalk(for: language)
            + ScenarioLibrary.courses(for: language).flatMap { $0.stops.map(\.scenario) }
            + ScenarioLibrary.situations(for: language).filter { !MalmunPro.shared.isLocked($0) }
        var seen = Set<String>()
        return all
            .filter { lastSeen[$0.key] != nil && seen.insert($0.key).inserted }
            .sorted { lastSeen[$0.key]! < lastSeen[$1.key]! }
            .map(lesson(from:))
    }
}

// MARK: - Missed lines

/// 퇴근길에 말해 봤지만 잘 안 된 문장. 복습 맨 앞에 다시 나오고, 맞게 말하면 빠진다.
enum DriveMissed {
    static let limit = 60

    private static func key(_ language: AppLanguage) -> String { "drive.missed.\(language.rawValue)" }

    static func lines(for language: AppLanguage) -> [DriveLine] {
        let saved = UserDefaults.standard.array(forKey: key(language)) as? [[String]] ?? []
        return saved.compactMap { $0.count == 2 ? DriveLine(role: .speak, text: $0[0], meaning: $0[1]) : nil }
    }

    static func add(_ line: DriveLine, language: AppLanguage) {
        var all = lines(for: language).filter { $0.text != line.text }
        all.append(DriveLine(role: .speak, text: line.text, meaning: line.meaning))
        save(Array(all.suffix(limit)), language)
    }

    static func remove(_ text: String, language: AppLanguage) {
        save(lines(for: language).filter { $0.text != text }, language)
    }

    private static func save(_ lines: [DriveLine], _ language: AppLanguage) {
        UserDefaults.standard.set(lines.map { [$0.text, $0.meaning] }, forKey: key(language))
    }
}

// MARK: - Settings

/// 퇴근길 모드 설정. 화면(@AppStorage)과 엔진이 같은 키를 쓴다.
enum DriveSettings {
    static let rateKey = "drive.rate"
    static let gapKey = "drive.gap"
    static let repeatKey = "drive.repeatTwice"
    static let sourceKey = "drive.source"
    static let voiceKey = "drive.voice"
    static let guideSeenKey = "drive.guideSeen"

    /// 말하기 속도 (기본 속도의 배수)
    static var rate: Double { UserDefaults.standard.object(forKey: rateKey) as? Double ?? 0.9 }
    /// 내가 말해 볼 시간 배수 (1 = 보통)
    static var gap: Double { UserDefaults.standard.object(forKey: gapKey) as? Double ?? 1.0 }
    /// 정답을 한 번 더 들려줄지
    static var repeatTwice: Bool { UserDefaults.standard.object(forKey: repeatKey) as? Bool ?? true }
    /// 목소리로 조작 (말해 볼 차례에 마이크로 듣기)
    static var voice: Bool { UserDefaults.standard.object(forKey: voiceKey) as? Bool ?? true }
    static var source: DriveSource {
        DriveSource(rawValue: UserDefaults.standard.string(forKey: sourceKey) ?? "") ?? .review
    }

    /// 이어 듣기 위치 (언어·소스별)
    static func cursorKey(_ source: DriveSource, _ language: AppLanguage) -> String {
        "drive.cursor.\(language.rawValue).\(source.rawValue)"
    }
}
