import AVFoundation
import CryptoKit

// 앱과 위젯(오늘의 한마디 듣기)이 같이 쓴다 — 어디서 읽든 같은 소리가 나게.

/// 그 언어에서 가장 좋은 목소리 (고음질 > 향상 > 기본).
/// 품질이 같으면 시스템 기본 목소리를 쓴다 — 같은 '기본' 품질에 Eloquence(Eddy·Grandpa 등) 같은
/// 기계음 목소리가 섞여 있어서, 품질만 보고 고르면 그쪽이 뽑혀 발음이 뭉개진다.
enum SpeechVoice {
    /// 한 언어에 한 번만 고른다. `speechVoices()` 는 기기에 깔린 목소리를 음성 서비스에 물어
    /// 전부 객체로 만들어 오는 무거운 호출인데, 말할 때마다 · 홈을 그릴 때마다 메인 스레드에서 불러
    /// 앱이 멈칫했다. 목소리를 새로 받거나 지우면 시스템이 알려 주니 그때만 다시 고른다.
    static func best(code: String) -> AVSpeechSynthesisVoice? {
        cache.voice(for: code) { lookup(code: code) }
    }

    private static let cache = VoiceCache()

    private static func lookup(code: String) -> AVSpeechSynthesisVoice? {
        let system = AVSpeechSynthesisVoice(language: code)
        let natural = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language == code
                && !$0.identifier.hasPrefix("com.apple.eloquence")
                && !$0.voiceTraits.contains(.isNoveltyVoice)
                && !$0.voiceTraits.contains(.isPersonalVoice)
        }
        guard let top = natural.max(by: { $0.quality.rawValue < $1.quality.rawValue }),
              top.quality.rawValue > (system?.quality.rawValue ?? 0) else { return system }
        return top
    }
}

/// 언어 코드 → 고른 목소리. 목소리 목록이 바뀌면 비운다.
private final class VoiceCache: @unchecked Sendable {
    private let lock = NSLock()
    private var voices: [String: AVSpeechSynthesisVoice?] = [:]
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(
            forName: AVSpeechSynthesizer.availableVoicesDidChangeNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            guard let self else { return }
            self.lock.withLock { self.voices.removeAll() }
        }
    }

    func voice(for code: String, pick: () -> AVSpeechSynthesisVoice?) -> AVSpeechSynthesisVoice? {
        if let known = lock.withLock({ voices[code] }) { return known }
        let picked = pick()
        lock.withLock { voices[code] = .some(picked) }
        return picked
    }
}

/// 기본 문장을 미리 읽혀 둔 소리 파일 (`scripts/make_voice_audio.py` 가 만든다).
/// 앱 안 `Voice/<목소리 언어 코드>/<문장 키>.mp3`. 문장 키는 문장 원문(UTF-8) SHA-1 의 앞 16자.
enum VoiceClips {
    /// 연습 화면에서 트는 빠르기 (배우는 사람에게 조금 천천히)
    static let practiceRate: Float = 0.9

    static func key(for text: String) -> String {
        Insecure.SHA1.hash(data: Data(text.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    /// 이 문장의 소리 파일. 없으면 nil — 아이폰 목소리로 읽는다.
    static func url(for text: String, code: String, bundle: Bundle = .main) -> URL? {
        bundle.url(forResource: key(for: text), withExtension: "mp3", subdirectory: "Voice/\(code)")
    }
}
