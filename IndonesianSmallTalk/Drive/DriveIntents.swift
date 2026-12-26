import AppIntents
import CoreSpotlight
import CoreTransferable
import Foundation

// MARK: - Siri · 단축어

/// "말문 퇴근길 연습 시작" — 앱을 열지 않고 바로 소리로 시작한다.
/// 단축어 앱 ▸ 자동화 ▸ 'CarPlay에 연결될 때' 에 이 동작을 걸면 차에 타자마자 시작된다.
struct StartDriveIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource = "퇴근길 연습 시작"
    static var description = IntentDescription("배우는 언어로 퇴근길 듣기 연습을 이어서 시작해요.")

    @MainActor
    func perform() async throws -> some IntentResult {
        let session = DriveSession.shared
        if session.isActive { session.play() } else { session.start() }
        return .result()
    }
}

struct PauseDriveIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource = "퇴근길 연습 멈추기"
    static var description = IntentDescription("퇴근길 듣기 연습을 잠시 멈춰요.")

    @MainActor
    func perform() async throws -> some IntentResult {
        DriveSession.shared.pause()
        return .result()
    }
}

/// "말문 계속" — 멈춘 자리에서 이어서
struct ResumeDriveIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource = "퇴근길 연습 계속"
    static var description = IntentDescription("멈춘 자리부터 퇴근길 듣기 연습을 이어서 들어요.")

    @MainActor
    func perform() async throws -> some IntentResult {
        let session = DriveSession.shared
        if session.isActive { session.play() } else { session.start() }
        return .result()
    }
}

/// "말문 다음" — 다음 문장
struct NextLineIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource = "다음 문장"
    static var description = IntentDescription("퇴근길 연습에서 다음 문장으로 넘어가요.")

    @MainActor
    func perform() async throws -> some IntentResult {
        DriveSession.shared.next()
        return .result()
    }
}

/// "말문 다시" — 지금 문장 한 번 더
struct RepeatLineIntent: AudioPlaybackIntent {
    static var title: LocalizedStringResource = "한 번 더 듣기"
    static var description = IntentDescription("퇴근길 연습에서 지금 문장을 한 번 더 들어요.")

    @MainActor
    func perform() async throws -> some IntentResult {
        DriveSession.shared.previous()
        return .result()
    }
}

// MARK: - 내 표현 (Spotlight · Siri 가 찾는 것)

/// 열어 달라는 내 표현. ContentView 가 '내 표현' 탭으로 옮기고, MyPhrasesView 가 연습 화면으로 열고 비운다.
@MainActor @Observable
final class PhraseOpenRequest {
    static let shared = PhraseOpenRequest()
    private init() { }
    var phraseID: UUID?
}

struct PhraseEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "내 표현")
    static let defaultQuery = PhraseQuery()

    let id: UUID
    @Property(title: "문장")
    var text: String
    @Property(title: "뜻")
    var meaning: String
    let context: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(text)", subtitle: "\(meaning)")
    }

    init(_ phrase: MyPhrase) {
        id = phrase.id
        context = phrase.context
        text = phrase.text
        meaning = phrase.meaning
    }

    /// 지금 배우는 언어의 내 표현. 화면 없이 불려도 파일에서 읽는다 (→ DriveContent.phrases).
    @MainActor
    static func all() -> [PhraseEntity] {
        DriveContent.phrases().map(PhraseEntity.init)
    }

    /// Spotlight 에 싣는 표현을 지금 것에 맞춘다. 앱을 열 때와 뒤로 보낼 때 부른다.
    @MainActor
    static func reindex() async {
        guard #available(iOS 18.0, *) else { return }
        let index = CSSearchableIndex.default()
        try? await index.deleteAppEntities(ofType: PhraseEntity.self)
        try? await index.indexAppEntities(all())
    }
}

/// 단축어에서 다른 앱으로 넘길 때는 "문장 — 뜻" 글로.
extension PhraseEntity: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation(exporting: { $0.meaning.isEmpty ? $0.text : "\($0.text) — \($0.meaning)" })
    }
}

@available(iOS 18.0, *)
extension PhraseEntity: IndexedEntity {
    var attributeSet: CSSearchableItemAttributeSet {
        let set = defaultAttributeSet
        set.textContent = [text, meaning, context].filter { !$0.isEmpty }.joined(separator: "\n")
        return set
    }
}

struct PhraseQuery: EntityStringQuery {
    @MainActor
    func entities(for identifiers: [UUID]) async throws -> [PhraseEntity] {
        let wanted = Set(identifiers)
        return PhraseEntity.all().filter { wanted.contains($0.id) }
    }

    /// 문장 · 뜻 · 상황에서 찾는다 (대소문자 · 악센트 무시).
    @MainActor
    func entities(matching string: String) async throws -> [PhraseEntity] {
        let query = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return PhraseEntity.all().filter { entity in
            [entity.text, entity.meaning, entity.context].contains {
                $0.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
            }
        }
    }

    @MainActor
    func suggestedEntities() async throws -> [PhraseEntity] {
        Array(PhraseEntity.all().prefix(20))
    }
}

/// 내 표현을 연습 화면으로 연다. Spotlight · Siri 결과를 누르면 여기로 온다.
struct OpenPhraseIntent: OpenIntent {
    static var title: LocalizedStringResource = "내 표현 열기"
    static var description = IntentDescription("저장한 표현을 골라 연습 화면으로 열어요.")

    @Parameter(title: "내 표현", description: "연습할 저장한 표현")
    var target: PhraseEntity

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        PhraseOpenRequest.shared.phraseID = target.id
        return .result()
    }
}

/// "말문에 표현 저장" — 번역 앱 같은 다른 앱이 넘긴 글도 받아 지금 배우는 언어의 내 표현에 담는다.
/// 화면의 '표현 추가'(AddPhraseView)와 같은 규칙: 문장 · 뜻 둘 다 있어야 하고, 앞뒤 공백은 뗀다.
struct AddPhraseIntent: AppIntent {
    static var title: LocalizedStringResource = "내 표현 저장"
    static var description = IntentDescription("배우는 언어 문장과 뜻을 내 표현에 저장해요.")

    @Parameter(title: "문장", description: "배우는 언어로 된 문장",
               requestValueDialog: IntentDialog("저장할 문장을 알려 주세요."))
    var text: String

    @Parameter(title: "뜻", description: "문장의 뜻",
               requestValueDialog: IntentDialog("뜻은 무엇인가요?"))
    var meaning: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$text) 저장") {
            \.$meaning
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<PhraseEntity> & ProvidesDialog {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let meaning = meaning.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw $text.needsValueError() }
        guard !meaning.isEmpty else { throw $meaning.needsValueError() }
        let phrase = MyPhrase(indonesian: text, korean: meaning)
        PhraseStore.shared.add(phrase)
        return .result(value: PhraseEntity(phrase), dialog: IntentDialog("내 표현에 저장했어요."))
    }
}

/// "말문 며칠 연속 연습했어?" — 지금 배우는 언어의 연속 연습일(연습 기록 화면과 같은 셈).
struct PracticeStreakIntent: AppIntent {
    static var title: LocalizedStringResource = "연속 연습일"
    static var description = IntentDescription("지금 배우는 언어로 며칠 연속 연습했는지 알려 줘요.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let streak = PracticeHistoryStore.shared.stats(for: .learning).currentStreak
        let dialog = streak == 0
            ? IntentDialog("아직 이어진 연습이 없어요. 오늘 연습하면 첫날이 돼요.")
            : IntentDialog("\(streak)일 연속으로 연습했어요.")
        return .result(value: streak, dialog: dialog)
    }
}

struct MalmunShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartDriveIntent(),
            phrases: ["\(.applicationName)에서 퇴근길 연습 시작해 줘", "\(.applicationName) 퇴근길 연습 시작"],
            shortTitle: "퇴근길 연습",
            systemImageName: "car.fill"
        )
        AppShortcut(
            intent: ResumeDriveIntent(),
            phrases: ["\(.applicationName) 이어서 들려줘", "\(.applicationName) 계속"],
            shortTitle: "이어서 듣기",
            systemImageName: "play.fill"
        )
        AppShortcut(
            intent: NextLineIntent(),
            phrases: ["\(.applicationName) 다음 문장 들려줘", "\(.applicationName) 다음"],
            shortTitle: "다음 문장",
            systemImageName: "forward.end.fill"
        )
        AppShortcut(
            intent: RepeatLineIntent(),
            phrases: ["\(.applicationName) 한 번 더 들려줘", "\(.applicationName) 다시"],
            shortTitle: "한 번 더",
            systemImageName: "gobackward"
        )
        AppShortcut(
            intent: PauseDriveIntent(),
            phrases: ["\(.applicationName) 연습 그만할래", "\(.applicationName) 연습 멈춰"],
            shortTitle: "연습 멈추기",
            systemImageName: "pause.fill"
        )
        AppShortcut(
            intent: OpenPhraseIntent(),
            phrases: ["\(.applicationName)에서 \(\.$target) 연습할래", "\(.applicationName)에서 \(\.$target) 연습"],
            shortTitle: "내 표현 연습",
            systemImageName: "text.bubble.fill"
        )
        AppShortcut(
            intent: AddPhraseIntent(),
            phrases: [
                "\(.applicationName)에 내 표현 저장해 줘",
                "\(.applicationName)에 표현 저장",
                "\(.applicationName) 내 표현에 추가"
            ],
            shortTitle: "내 표현 저장",
            systemImageName: "plus.bubble.fill"
        )
        AppShortcut(
            intent: PracticeStreakIntent(),
            phrases: [
                "\(.applicationName) 연속 연습일 며칠이야",
                "\(.applicationName) 며칠 연속 연습했어",
                "\(.applicationName) 연속 기록"
            ],
            shortTitle: "연속 연습일",
            systemImageName: "flame.fill"
        )
    }
}
