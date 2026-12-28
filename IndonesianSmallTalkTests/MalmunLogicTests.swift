//
//  MalmunLogicTests.swift
//  말문
//
//  말문의 값이 달린 셈들 — 말한 문장을 알아듣는 유사도, 붙여 넣은 대화 읽기,
//  연속 연습 일수, 시간대 · 언어 고르기.
//

import SwiftUI
import XCTest
@testable import IndonesianSmallTalk

@MainActor
final class MalmunLogicTests: XCTestCase {

    private var savedLearning: String?

    override func setUp() async throws {
        savedLearning = LanguagePrefs.defaults.string(forKey: LanguagePrefs.learningKey)
        let spaced = AppLanguage.native == .indonesian ? AppLanguage.english : .indonesian
        AppLanguage.learning = spaced
    }

    override func tearDown() async throws {
        LanguagePrefs.defaults.set(savedLearning, forKey: LanguagePrefs.learningKey)
    }

    // MARK: - 홈 카드

    /// 딱지가 길어도(다른 언어 · 큰 글씨) 카드가 주어진 폭을 넘지 않는다. 넘으면 홈 전체가 화면보다 넓어져 양쪽이 잘렸다.
    func testScenarioCardStaysWithinTheScreenWidth() {
        let width: CGFloat = 375 - 18 * 2
        for badge in [ScenarioCardBadge.userAdded, .sharedByMe, .sharedByFriend] {
            for size in [DynamicTypeSize.large, .xxxLarge, .accessibility3] {
                let card = ScenarioCard(scenario: ConversationData.scenarioWork, isLocked: true, badge: badge,
                                        onTap: {}, onVoiceTap: {})
                    .environment(\.dynamicTypeSize, size)
                let fitted = UIHostingController(rootView: card).sizeThatFits(in: CGSize(width: width, height: 2000))
                XCTAssertLessThanOrEqual(fitted.width, width + 0.5, "\(badge) · \(size)")
            }
        }
    }

    /// 기본 시나리오의 설명은 배우는 말(인도네시아어)로 쓴다. 한국어가 섞이면 다른 언어 화면에 그대로 보인다.
    func testBuiltInDescriptionsHaveNoKorean() {
        for scenario in ConversationData.allScenarios {
            XCTAssertNil(scenario.description.range(of: "[가-힣]", options: .regularExpression), scenario.title)
        }
    }

    // MARK: - 알아듣기

    func testNormalizeDropsPunctuationCaseAndExtraSpaces() {
        XCTAssertEqual(SpeechManager.normalizeForMatch("  Apa   kabar?!  "), "apa kabar")
        XCTAssertEqual(SpeechManager.normalizeForMatch("Saya mau 2 kopi, ya 😊"), "saya mau 2 kopi ya")
    }

    func testIdenticalSentenceScoresFull() {
        XCTAssertEqual(SpeechManager.similarityScore(spoken: "Apa kabar?", target: "apa kabar"), 1, accuracy: 1e-9)
    }

    func testCompletelyDifferentSentenceScoresLow() {
        let score = SpeechManager.similarityScore(spoken: "terima kasih", target: "selamat pagi")
        XCTAssertLessThan(score, 0.2, "매칭 문턱(0.2)을 넘지 않아야 한다")
    }

    func testCloseMispronunciationStillPassesTheThreshold() {
        let score = SpeechManager.similarityScore(spoken: "saya mau pesan kopi susu", target: "Saya mau pesan kopi susu, ya.")
        XCTAssertGreaterThan(score, 0.8)
        let typo = SpeechManager.similarityScore(spoken: "sayamau pesen kopi", target: "saya mau pesan kopi")
        XCTAssertGreaterThan(typo, 0.2)
        XCTAssertLessThan(typo, 1)
    }

    func testEmptyInputsDoNotCrashAndScoreZero() {
        XCTAssertEqual(SpeechManager.similarityScore(spoken: "", target: "apa kabar"), 0)
        XCTAssertEqual(SpeechManager.similarityScore(spoken: "apa", target: ""), 0)
        XCTAssertEqual(SpeechManager.similarityScore(spoken: "", target: "!!!"), 0)
    }

    func testScoreIsBetweenZeroAndOne() {
        let pairs = [("a", "abc def"), ("kopi kopi kopi", "kopi"), ("xyz", "a b c d e f g")]
        for (spoken, target) in pairs {
            let s = SpeechManager.similarityScore(spoken: spoken, target: target)
            XCTAssertGreaterThanOrEqual(s, 0)
            XCTAssertLessThanOrEqual(s, 1)
        }
    }

    func testLanguagesWithoutSpacesAreComparedByCharacter() {
        AppLanguage.learning = AppLanguage.native == .japanese ? .chinese : .japanese
        // 띄어 쓰지 않는 말을 낱말로 나누면 문장 전체가 한 낱말이라, 한 글자만 틀려도 낱말 점수가 0 이 된다.
        let score = SpeechManager.similarityScore(spoken: "コーヒーをください", target: "コーヒーください")
        XCTAssertGreaterThan(score, 0.8)
    }

    // MARK: - 읽어 주기

    /// 읽어 줄 글은 이모지만 빼고 구두점 · 대소문자는 둔다 (목소리가 쉼표에서 쉬고 물음표에서 올린다).
    func testSpokenTextDropsEmojiButKeepsPunctuation() {
        XCTAssertEqual(SpeechManager.spokenText("Selamat pagi! Cuacanya bagus ya hari ini? ☀️"),
                       "Selamat pagi! Cuacanya bagus ya hari ini?")
        XCTAssertEqual(SpeechManager.spokenText("Iya, cerah sekali! 🌿 Bikin semangat 👍🏽"), "Iya, cerah sekali! Bikin semangat")
        XCTAssertEqual(SpeechManager.spokenText("こんにちは！元気ですか？"), "こんにちは！元気ですか？")
        XCTAssertEqual(SpeechManager.spokenText("It's 30°C — nice, isn't it?"), "It's 30°C — nice, isn't it?")
        XCTAssertEqual(SpeechManager.spokenText("3 people, 2:30 pm #1"), "3 people, 2:30 pm #1")
        XCTAssertEqual(SpeechManager.spokenText("👍"), "👍", "남는 글이 없으면 원문 그대로")
    }

    /// 기본 문장(스몰토크 · 하루 코스 · 상황별 회화)은 여섯 언어 모두 미리 읽혀 둔 소리 파일이 앱에 들어 있고, 직접 쓴 문장은 없다(아이폰 목소리로 읽는다).
    func testEveryBuiltInLineHasAVoiceClip() {
        XCTAssertEqual(VoiceClips.key(for: "Where is the bathroom?"), "f69d3b47de4420bf", "스크립트와 같은 키")
        for language in AppLanguage.allCases {
            var lines: [String] = []
            func walk(_ node: ConversationNode) { lines.append(node.text); node.children.forEach(walk) }
            ScenarioLibrary.all(for: language).forEach { walk($0.root) }
            XCTAssertGreaterThan(lines.count, 300, language.rawValue)
            let missing = lines.filter { VoiceClips.url(for: $0, code: language.speechCode) == nil }
            XCTAssertTrue(missing.isEmpty, "\(language.rawValue): 소리 파일이 없는 문장 \(missing.count)개 \(missing.prefix(3))")
        }
        XCTAssertNil(VoiceClips.url(for: "A sentence the user typed themselves.", code: "en-US"))
    }

    // MARK: - 퇴근길 복습

    func testMissedDriveLinesComeBackFirstAndLeaveWhenSaidRight() {
        let lang = AppLanguage.learning
        let before = DriveMissed.lines(for: lang)
        DriveMissed.add(DriveLine(role: .listen, text: "__a", meaning: "가"), language: lang)
        DriveMissed.add(DriveLine(role: .speak, text: "__b", meaning: "나"), language: lang)
        DriveMissed.add(DriveLine(role: .speak, text: "__a", meaning: "가"), language: lang)   // 다시 틀리면 한 번만, 맨 뒤로
        XCTAssertEqual(DriveMissed.lines(for: lang).suffix(2).map(\.text), ["__b", "__a"])
        XCTAssertTrue(DriveMissed.lines(for: lang).allSatisfy { $0.role == .speak })

        let first = DriveContent.lessons(for: .review, language: lang).first
        XCTAssertTrue(first?.id.hasPrefix("review-") ?? false)

        DriveMissed.remove("__a", language: lang)
        DriveMissed.remove("__b", language: lang)
        XCTAssertEqual(DriveMissed.lines(for: lang), before)
    }

    /// 퇴근길은 늘 처음부터가 아니라 고른 장면부터 들을 수 있다 (피드백: 53개 중 가운데 장면부터 듣고 싶다).
    func testDriveStartsFromTheChosenSceneAndJumpsWhileListening() {
        let d = UserDefaults.standard
        let cursorKey = DriveSettings.cursorKey(.conversations, .learning)
        let savedSource = d.string(forKey: DriveSettings.sourceKey)
        let savedCursor = d.object(forKey: cursorKey)
        defer {
            DriveSession.shared.stop()
            d.set(savedSource, forKey: DriveSettings.sourceKey)
            d.set(savedCursor, forKey: cursorKey)
        }
        let titles = DriveSession.shared.lessonTitles(for: .conversations)
        XCTAssertGreaterThan(titles.count, 3)

        DriveSession.shared.start(.conversations, lessonIndex: 3)
        XCTAssertEqual(DriveSession.shared.lessonPosition.index, 4)
        XCTAssertEqual(d.integer(forKey: cursorKey), 3, "다음에 열어도 고른 장면부터 잇는다")

        DriveSession.shared.jump(toLesson: 1)
        XCTAssertEqual(DriveSession.shared.lessonPosition.index, 2)
        XCTAssertEqual(DriveSession.shared.lesson?.title, titles[1])

        DriveSession.shared.jump(toLesson: titles.count)   // 없는 장면은 무시
        XCTAssertEqual(DriveSession.shared.lessonPosition.index, 2)
    }

    func testMissedDriveLinesAreCapped() {
        let lang = AppLanguage.learning
        for i in 0..<(DriveMissed.limit + 5) { DriveMissed.add(DriveLine(role: .speak, text: "__cap\(i)", meaning: ""), language: lang) }
        XCTAssertEqual(DriveMissed.lines(for: lang).count, DriveMissed.limit)
        for i in 0..<(DriveMissed.limit + 5) { DriveMissed.remove("__cap\(i)", language: lang) }
    }

    // MARK: - 붙여 넣은 학습 노트

    func testStudyNoteSplitsWordsAndPhrases() {
        let result = StudyNoteImporter.parse("""
        W: take ~ off my plate | (일을) 덜어주다 | AI did take some things off my plate. | AI 가 일을 덜어 줬다.
        1. **P:** I want to write down why. | 왜 그런지 적어 두고 싶다. | 도입에서 글의 목적을 한 줄로
        - 단어: ship | 출시하다
        """)
        XCTAssertEqual(result.words.map(\.text), ["take ~ off my plate", "ship"])
        XCTAssertEqual(result.words[0].extra, "AI did take some things off my plate.")
        XCTAssertEqual(result.words[0].extraMeaning, "AI 가 일을 덜어 줬다.")
        XCTAssertEqual(result.words[1].extra, "")
        XCTAssertEqual(result.phrases.map(\.text), ["I want to write down why."])
        XCTAssertEqual(result.phrases[0].meaning, "왜 그런지 적어 두고 싶다.")
        XCTAssertEqual(result.phrases[0].extra, "도입에서 글의 목적을 한 줄로")
        XCTAssertTrue(result.issues.isEmpty)
    }

    func testStudyNoteSkipsWhatIAlreadyHave() {
        let result = StudyNoteImporter.parse("W: Ship | 출시하다\nW: ship | 내보내다\nW: spec | 명세\nP: ship | 문장으로는 처음",
                                             existingWords: ["Spec"])
        XCTAssertEqual(result.words.map(\.text), ["Ship"])
        XCTAssertEqual(result.phrases.count, 1)
        XCTAssertEqual(result.duplicateCount, 2)
    }

    func testStudyNoteReportsUnlabelledAndMeaninglessLines() {
        let result = StudyNoteImporter.parse("핵심 어휘\n\nW: fade\nP: | 뜻만\nW: fade | 옅어지다")
        XCTAssertEqual(result.items.count, 1)
        XCTAssertEqual(result.issues.map(\.lineNumber), [1, 3, 4])
    }

    func testStudyNotePromptAsksForTheSameFormatItReads() {
        let prompt = StudyNoteImporter.prompt(language: .english)
        XCTAssertTrue(prompt.hasSuffix("Text:\n"))
        // 요청문이 보여 준 형식 줄을 그대로 받아도 읽힌다
        let lines = prompt.components(separatedBy: "\n").filter { $0.hasPrefix("W:") || $0.hasPrefix("P:") }
        XCTAssertEqual(StudyNoteImporter.parse(lines.joined(separator: "\n")).items.count, 2)
    }

    // MARK: - 붙여 넣은 대화

    func testParsesTitleSpeakersAndMeanings() {
        let result = ScenarioImporter.parse("""
        제목: Di kafe / 카페에서
        A: Mau pesan apa? / 뭐 주문하실래요?
        B: Satu kopi susu, ya. | 카페라테 하나요.
        """)
        XCTAssertEqual(result.title, "Di kafe")
        XCTAssertEqual(result.titleMeaning, "카페에서")
        XCTAssertEqual(result.lines.count, 2)
        XCTAssertEqual(result.lines[0].speaker, .other)
        XCTAssertEqual(result.lines[0].text, "Mau pesan apa?")
        XCTAssertEqual(result.lines[0].meaning, "뭐 주문하실래요?")
        XCTAssertEqual(result.lines[1].speaker, .me)
        XCTAssertEqual(result.lines[1].meaning, "카페라테 하나요.")
        XCTAssertTrue(result.issues.isEmpty)
    }

    func testFlippingWhoIsFirstSwapsSpeakers() {
        let result = ScenarioImporter.parse("A: Halo\nB: Hai", firstIsOther: false)
        XCTAssertEqual(result.lines.map(\.speaker), [.me, .other])
    }

    func testCleansNumbersBulletsAndBold() {
        let result = ScenarioImporter.parse("""
        1. **A:** Selamat pagi
        - B: Pagi juga
        2) 상대: Apa kabar?
        """)
        XCTAssertEqual(result.lines.map(\.text), ["Selamat pagi", "Pagi juga", "Apa kabar?"])
        XCTAssertEqual(result.lines.map(\.speaker), [.other, .me, .other])
    }

    func testMeaningOnNextLineInParentheses() {
        let result = ScenarioImporter.parse("A: Terima kasih\n(고마워요)\nB: Sama-sama")
        XCTAssertEqual(result.lines.first?.meaning, "고마워요")
        XCTAssertEqual(result.lines.count, 2)
    }

    func testSameSpeakerTwiceIsMergedIntoOneTurn() {
        let result = ScenarioImporter.parse("A: Halo / 안녕\nA: Apa kabar? / 잘 지내?\nB: Baik")
        XCTAssertEqual(result.lines.count, 2)
        XCTAssertEqual(result.lines[0].text, "Halo Apa kabar?")
        XCTAssertEqual(result.lines[0].meaning, "안녕 잘 지내?")
        XCTAssertEqual(result.mergedCount, 1)
    }

    func testSlashInsideSentenceIsNotAMeaningSeparator() {
        let result = ScenarioImporter.parse("A: Buka 24/7")
        XCTAssertEqual(result.lines.first?.text, "Buka 24/7")
        XCTAssertEqual(result.lines.first?.meaning, "")
    }

    func testUnlabelledAndEmptyLinesAreReportedWithLineNumbers() {
        let result = ScenarioImporter.parse("A: Halo\n\nHalo tanpa label\nB:   ")
        XCTAssertEqual(result.lines.count, 1)
        XCTAssertEqual(result.issues.map(\.lineNumber), [3, 4])
    }

    func testCodeFencesAndWindowsLineEndingsAreIgnored() {
        let result = ScenarioImporter.parse("```\r\nA: Halo\r\nB: Hai\r\n```")
        XCTAssertEqual(result.lines.map(\.text), ["Halo", "Hai"])
        XCTAssertTrue(result.issues.isEmpty)
    }

    // MARK: - 연습 기록

    private func record(_ date: Date, lines: Int = 3) -> PracticeRecord {
        PracticeRecord(date: date, language: "id", scenarioKey: "", title: "", titleMeaning: "",
                       mode: .text, score: nil, lines: lines)
    }

    func testStreakCountsBackFromTodayOrYesterday() {
        let cal = Calendar(identifier: .gregorian)
        let now = cal.date(from: DateComponents(year: 2026, month: 11, day: 27, hour: 9))!
        func day(_ offset: Int) -> Date { cal.date(byAdding: .day, value: -offset, to: now)! }

        XCTAssertEqual(PracticeHistoryStore.Stats(records: [day(0), day(1), day(2), day(4)].map { record($0) },
                                                  now: now, calendar: cal).currentStreak, 3)
        XCTAssertEqual(PracticeHistoryStore.Stats(records: [day(1), day(2)].map { record($0) },
                                                  now: now, calendar: cal).currentStreak, 2,
                       "아침에 아직 안 했어도 어제까지의 연속은 살아 있다")
        XCTAssertEqual(PracticeHistoryStore.Stats(records: [day(2), day(3)].map { record($0) },
                                                  now: now, calendar: cal).currentStreak, 0)
        XCTAssertEqual(PracticeHistoryStore.Stats(records: [day(0), day(0)].map { record($0) },
                                                  now: now, calendar: cal).currentStreak, 1,
                       "하루에 두 번 해도 하루다")
    }

    func testStatsTotals() {
        let stats = PracticeHistoryStore.Stats(records: [record(Date(), lines: 4), record(Date(), lines: 6)])
        XCTAssertEqual(stats.totalSessions, 2)
        XCTAssertEqual(stats.linesPracticed, 10)
        XCTAssertEqual(stats.thisWeekCount, 2)
    }

    func testTipMomentsAreBiggestFirstAndOnlyOncePassed() {
        XCTAssertTrue(MalmunTipMoments.reached(sessions: 29, lines: 299).isEmpty)
        XCTAssertEqual(MalmunTipMoments.reached(sessions: 120, lines: 300).map(\.id),
                       ["sessions.100", "sessions.30", "lines.300"])
    }

    // MARK: - 시간대 · 언어

    func testTimeSlotBoundaries() {
        XCTAssertEqual(TimeSlot.containing(hour: 6), .earlyMorning)
        XCTAssertEqual(TimeSlot.containing(hour: 8), .earlyMorning)
        XCTAssertEqual(TimeSlot.containing(hour: 12), .lunch)
        XCTAssertEqual(TimeSlot.containing(hour: 20), .evening)
        XCTAssertEqual(TimeSlot.containing(hour: 21), .night)
        XCTAssertEqual(TimeSlot.containing(hour: 3), .night)
    }

    func testLanguageFromLocaleCode() {
        XCTAssertEqual(AppLanguage(localeCode: "zh-Hant-TW"), .chinese)
        XCTAssertEqual(AppLanguage(localeCode: "id_ID"), .indonesian)
        XCTAssertEqual(AppLanguage(localeCode: "es-419"), .spanish)
        XCTAssertNil(AppLanguage(localeCode: "fr-FR"))
    }

    func testLearningLanguageIsNeverTheScreenLanguage() {
        LanguagePrefs.defaults.set(AppLanguage.native.rawValue, forKey: LanguagePrefs.learningKey)
        XCTAssertNotEqual(AppLanguage.learning, AppLanguage.native)
        XCTAssertFalse(AppLanguage.learnable.contains(AppLanguage.native))
    }
    // MARK: - 코치 팁 번역

    /// 기본 스몰토크 · 하루 코스의 코치 팁은 한국어 원문이고, 번역표 네 언어에 모두 들어 있다.
    func testBuiltInCoachTipsAreKoreanAndTranslated() throws {
        var tips: [(String, CoachTip)] = []
        func walk(_ n: ConversationNode) {
            if let t = n.coachTip { tips.append((n.id, t)) }
            n.children.forEach(walk)
        }
        ConversationData.allScenarios.forEach { walk($0.root) }
        JourneyData.allCourses.forEach { $0.stops.forEach { walk($0.scenario.root) } }
        XCTAssertFalse(tips.isEmpty)

        let isHangul: (Character) -> Bool = { $0.unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) } }
        for code in ["en", "es", "ja", "zh-Hans"] {
            let url = try XCTUnwrap(Bundle.main.url(forResource: "translations.\(code)", withExtension: "json"))
            let table = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: url))
            for (id, _) in tips {
                for field in ["label", "tip", "why"] {
                    let value = table[ContentKey.coach(id, field)]
                    XCTAssertFalse(value?.isEmpty ?? true, "\(code) \(id) \(field) 번역 없음")
                    XCTAssertFalse(value?.contains(where: isHangul) ?? false, "\(code) \(id) \(field) 에 한글")
                }
            }
        }
        if AppLanguage.native == .korean {
            for (id, t) in tips { XCTAssertTrue(t.why.contains(where: isHangul), "\(id) 팁이 한국어가 아님") }
        }
    }
}
