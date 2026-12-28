import AppIntents
import AVFoundation
import WidgetKit

/// 홈 화면 위젯(PhraseWidget)이 그릴 오늘의 한마디들. 앱이 앱 그룹에 적어 두고 위젯은 읽기만 한다.
/// 같은 날에는 아침 알림과 같은 문장이다 (→ ComebackReminder.swift).
struct PhraseOfDay: Codable, Equatable {
    static let group = "group.com.devkoan.IndonesianSmallTalk"
    private static let key = "widget.phrases"
    static let url = URL(string: "com.devkoan.indonesiansmalltalk://widget")!

    /// 이 문장이 보이는 날의 0시.
    let day: Date
    let text: String
    let meaning: String
    /// 읽어 줄 말 ("id-ID").
    let voice: String

    static func load() -> [PhraseOfDay] {
        UserDefaults(suiteName: group)?.data(forKey: key)
            .flatMap { try? JSONDecoder().decode([PhraseOfDay].self, from: $0) } ?? []
    }

    /// 바뀌었을 때만 적고 위젯을 다시 그리게 한다.
    static func save(_ phrases: [PhraseOfDay]) {
        guard phrases != load() else { return }
        UserDefaults(suiteName: group)?.set(try? JSONEncoder().encode(phrases), forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

/// 위젯의 듣기 단추. 소리를 내는 동작이라 시스템이 앱 쪽에서 돌린다 — 앱 화면은 열리지 않는다.
struct SpeakPhraseIntent: AudioPlaybackIntent {
    static let title = LocalizedStringResource("오늘의 한마디")
    static let isDiscoverable = false

    @Parameter(title: "오늘의 한마디") var text: String
    @Parameter(title: "voice") var voice: String

    init() {}
    init(_ phrase: PhraseOfDay) { (text, voice) = (phrase.text, phrase.voice) }

    @MainActor func perform() async throws -> some IntentResult {
        await PhraseSpeaker.shared.speak(text, voice: voice)
        return .result()
    }
}

/// 한 문장을 끝까지 읽는다. 무음 모드에서도 들리고, 듣던 음악은 잠깐 작아졌다 돌아온다.
/// 연습 화면과 같은 소리로 — 미리 읽혀 둔 소리 파일이 있으면 그것을, 없으면 기기에서 가장 좋은 목소리로.
@MainActor
private final class PhraseSpeaker: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    static let shared = PhraseSpeaker()
    private let synthesizer = AVSpeechSynthesizer()
    private var clipPlayer: AVAudioPlayer?
    private var finish: CheckedContinuation<Void, Never>?

    func speak(_ text: String, voice: String) async {
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        clipPlayer?.stop()
        clipPlayer = nil
        done()
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        try? session.setActive(true)
        if let clip = VoiceClips.url(for: text, code: voice), let player = try? AVAudioPlayer(contentsOf: clip) {
            player.enableRate = true
            player.rate = VoiceClips.practiceRate
            player.delegate = self
            clipPlayer = player
            await withCheckedContinuation { finish = $0; if !player.play() { done() } }
        } else {
            synthesizer.delegate = self
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = SpeechVoice.best(code: voice)
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9
            await withCheckedContinuation { finish = $0; synthesizer.speak(utterance) }
        }
        if !synthesizer.isSpeaking, clipPlayer?.isPlaying != true { try? session.setActive(false, options: .notifyOthersOnDeactivation) }
    }

    private func done() { finish?.resume(); finish = nil }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in done() }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in done() }
    }
}
