import AVFoundation
import CryptoKit
import Speech

@MainActor
class SpeechManager: ObservableObject {
    // MARK: - TTS
    private let synthesizer = AVSpeechSynthesizer()

    // MARK: - STT
    /// 배우는 언어가 바뀔 수 있어서 들을 때마다 그 언어로 만든다.
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    @Published var isListening = false
    @Published var isSpeaking = false
    @Published var recognizedText = ""
    @Published var permissionGranted = false

    private var ttsDelegate: TTSDelegate?
    /// 미리 읽혀 둔 소리 파일을 틀 때 (VoiceClips)
    private var clipPlayer: AVAudioPlayer?
    private let clipDelegate = ClipDelegate()
    /// 세션을 맞추는 동안 멈춤·새 요청이 들어오면 앞선 요청은 버린다.
    private var speakGeneration = 0
    private var listenGeneration = 0

    // 정적 감지
    private var silenceTimer: Timer?
    private var hasSpeechBegun = false
    private var onSilenceDetected: (() -> Void)?
    private let silenceThreshold: Float = -40.0  // dB 기준
    private let silenceTimeout: TimeInterval = 2.0  // 말한 뒤 2초 정적이면 자동 종료

    init() {
        ttsDelegate = TTSDelegate { [weak self] in
            self?.isSpeaking = false
        }
        synthesizer.delegate = ttsDelegate
        Task { await prepareSession() }
    }

    // MARK: - Audio Session

    /// 연습용 세션(스피커 출력 + 녹음)이 이미 맞춰져 있는지. 퇴근길 모드가 바꿨으면 다시 맞춘다.
    private var sessionReady: Bool { AudioSessionQueue.owner == .speech }

    /// 세션 변경은 메인 스레드를 막지 않도록 전용 줄에서 한다.
    private func prepareSession() async {
        do {
            try await AudioSessionQueue.run { session in
                try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
                try session.setActive(true, options: .notifyOthersOnDeactivation)
            }
            AudioSessionQueue.owner = .speech
        } catch {
            print("Audio session setup failed: \(error)")
        }
    }

    /// 세션이 맞으면 바로, 아니면 맞춘 다음에 실행
    private func withSession(_ action: @escaping () -> Void) {
        if sessionReady { action(); return }
        Task {
            await prepareSession()
            action()
        }
    }

    // MARK: - Permissions

    func requestPermissions() async {
        let speechStatus = await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status)
            }
        }

        let audioStatus: Bool
        if #available(iOS 17.0, *) {
            audioStatus = await AVAudioApplication.requestRecordPermission()
        } else {
            audioStatus = await withCheckedContinuation { cont in
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    cont.resume(returning: granted)
                }
            }
        }

        permissionGranted = speechStatus == .authorized && audioStatus
    }

    // MARK: - TTS

    /// language 를 비우면 배우는 언어로 읽는다. 뜻을 읽을 때는 AppLanguage.native 를 넘긴다.
    func speak(_ text: String, language: AppLanguage? = nil, completion: (() -> Void)? = nil) {
        synthesizer.stopSpeaking(at: .immediate)
        clipPlayer?.stop()
        clipPlayer = nil
        speakGeneration += 1
        let generation = speakGeneration

        isSpeaking = true

        // 기본 문장은 미리 읽혀 둔 또렷한 소리로. 없는 문장(직접 쓴 문장 등)은 아래에서 아이폰 목소리로 읽는다.
        if let clip = VoiceClips.url(for: text, code: (language ?? AppLanguage.learning).speechCode),
           let player = try? AVAudioPlayer(contentsOf: clip) {
            player.enableRate = true
            player.rate = VoiceClips.practiceRate
            clipDelegate.onFinish = { [weak self] in
                // 아이폰 목소리와 같은 박자로 — 말이 끝나고 잠깐 쉰 뒤 다음으로
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    guard let self, generation == self.speakGeneration else { return }
                    self.isSpeaking = false
                    completion?()
                }
            }
            player.delegate = clipDelegate
            clipPlayer = player
            withSession { [weak self] in
                guard let self, generation == self.speakGeneration else { return }
                player.play()
            }
            return
        }

        let utterance = AVSpeechUtterance(string: Self.spokenText(text))
        utterance.voice = SpeechVoice.best(for: language ?? AppLanguage.learning)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.85
        utterance.postUtteranceDelay = 0.3

        ttsDelegate?.onFinish = { [weak self] in
            self?.isSpeaking = false
            completion?()
        }

        // 세션을 맞추는 사이 멈춤이나 다른 말 요청이 오면 이 말은 건너뛴다.
        withSession { [weak self] in
            guard let self, generation == self.speakGeneration else { return }
            self.synthesizer.speak(utterance)
        }
    }

    func stopSpeaking() {
        speakGeneration += 1
        synthesizer.stopSpeaking(at: .immediate)
        clipPlayer?.stop()
        clipPlayer = nil
        isSpeaking = false
    }

    // MARK: - STT (정적 감지 포함)

    /// onSilence: 말한 뒤 정적이 감지되면 자동 호출됨
    func startListening(onSilence: (() -> Void)? = nil) throws {
        stopListening()
        recognizedText = ""
        hasSpeechBegun = false
        self.onSilenceDetected = onSilence

        if sessionReady {
            try beginRecognition()
            return
        }
        // 세션을 맞추는 동안에도 화면은 바로 '듣는 중' 으로 보인다.
        let generation = listenGeneration
        isListening = true
        Task {
            await prepareSession()
            guard generation == listenGeneration else { return }
            do {
                try beginRecognition()
            } catch {
                print("Speech recognition start failed: \(error)")
                isListening = false
            }
        }
    }

    private func beginRecognition() throws {
        // 세션이 녹음용으로 안 맞았거나(실패·다른 앱이 가져감) 마이크가 없으면 입력 형식이 0Hz·0채널로 온다.
        // 그대로 installTap 하면 AVAudioEngine 이 ObjC 예외를 던져 앱이 죽으므로, 오류로 돌려준다.
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        guard recordingFormat.sampleRate > 0, recordingFormat.channelCount > 0 else {
            throw SpeechError.microphoneUnavailable
        }

        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: AppLanguage.learning.speechCode))
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest else { return }
        recognitionRequest.shouldReportPartialResults = true

        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self else { return }
            if let result {
                Task { @MainActor in
                    self.recognizedText = result.bestTranscription.formattedString
                    // 텍스트가 인식되면 말이 시작된 것
                    if !self.recognizedText.isEmpty {
                        self.hasSpeechBegun = true
                    }
                }
            }
            if error != nil || (result?.isFinal ?? false) {
                Task { @MainActor in
                    self.stopListening()
                }
            }
        }

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            recognitionRequest.append(buffer)
            self?.detectSilence(buffer: buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isListening = true
    }

    func stopListening() {
        listenGeneration += 1
        silenceTimer?.invalidate()
        silenceTimer = nil
        onSilenceDetected = nil
        hasSpeechBegun = false

        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false
    }

    // MARK: - 정적 감지

    private nonisolated func detectSilence(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return }

        // RMS 계산
        var sum: Float = 0
        for i in 0..<frameLength {
            let sample = channelData[i]
            sum += sample * sample
        }
        let rms = sqrt(sum / Float(frameLength))
        let db = 20 * log10(max(rms, 1e-9))

        let isSilent = db < -40.0

        Task { @MainActor in
            self.handleSilenceState(isSilent: isSilent)
        }
    }

    private func handleSilenceState(isSilent: Bool) {
        if isSilent && hasSpeechBegun {
            // 말한 뒤 조용해짐 → 타이머 시작 (아직 없으면)
            if silenceTimer == nil {
                silenceTimer = Timer.scheduledTimer(withTimeInterval: silenceTimeout, repeats: false) { [weak self] _ in
                    Task { @MainActor in
                        guard let self, self.isListening else { return }
                        let callback = self.onSilenceDetected
                        self.stopListening()
                        callback?()
                    }
                }
            }
        } else if !isSilent {
            // 소리가 들리면 타이머 리셋
            silenceTimer?.invalidate()
            silenceTimer = nil
        }
    }

    // MARK: - Matching

    func bestMatch(from choices: [ConversationNode]) -> ConversationNode? {
        guard !recognizedText.isEmpty else { return nil }
        let spoken = Self.normalizeForMatch(recognizedText)
        guard !spoken.isEmpty else { return nil }

        var bestScore = 0.0
        var bestNode: ConversationNode?

        for choice in choices {
            let target = Self.normalizeForMatch(choice.text)
            let score = similarity(spoken, target)
            if score > bestScore {
                bestScore = score
                bestNode = choice
            }
        }

        // 최소 유사도 20% 이상이어야 매칭
        return bestScore >= 0.2 ? bestNode : nil
    }

    /// 읽어 줄 글 손질: 이모지 · 그림 기호만 뺀다. 쉼표 · 물음표 · 대소문자는 그대로 둔다 —
    /// 목소리가 거기서 쉬고 억양을 올린다. (예전에는 비교용 정규화를 거쳐 구두점까지 지운 글을 읽어
    /// 문장이 쉼 없이 한 덩어리로 밋밋하게 들렸다)
    nonisolated static func spokenText(_ s: String) -> String {
        let kept = s.unicodeScalars.filter { u in
            let p = u.properties
            if p.isEmojiPresentation || p.isEmojiModifier || p.isVariationSelector || u.value == 0x200D { return false }
            // 그림 기호(☀ ♥ ✓ …). ° © 같은 글 속 기호는 둔다
            return !(p.generalCategory == .otherSymbol && u.value >= 0x2000)
        }
        let cleaned = String(String.UnicodeScalarView(kept))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return cleaned.isEmpty ? s : cleaned
    }

    /// 비교용 정규화: 소문자화 + 문자/숫자/공백만 남김(구두점·이모지 제거) + 공백 압축
    static func normalizeForMatch(_ s: String) -> String {
        let lowered = s.lowercased()
        let scalars = lowered.unicodeScalars.map { scalar -> Character in
            if CharacterSet.letters.contains(scalar) || CharacterSet.decimalDigits.contains(scalar) {
                return Character(scalar)
            }
            return " "
        }
        return String(scalars)
            .split(separator: " ", omittingEmptySubsequences: true)
            .joined(separator: " ")
    }

    private func similarity(_ a: String, _ b: String) -> Double {
        Self.similarityScore(spoken: a, target: b, alreadyNormalized: true)
    }

    /// 발화와 타겟 문장의 유사도(0.0~1.0). 이미 정규화된 문자열이 아니면 자동 정규화.
    static func similarityScore(spoken: String, target: String, alreadyNormalized: Bool = false) -> Double {
        let a = alreadyNormalized ? spoken : normalizeForMatch(spoken)
        let b = alreadyNormalized ? target : normalizeForMatch(target)

        // 띄어 쓰지 않는 언어(일본어·중국어)는 글자 하나를 낱말 하나로 본다.
        let byChar = AppLanguage.learning.writesWithoutSpaces
        let aWords = byChar ? Set(a.filter { $0 != " " }.map { String($0) }) : Set(a.split(separator: " ").map { String($0) })
        let bWords = byChar ? Set(b.filter { $0 != " " }.map { String($0) }) : Set(b.split(separator: " ").map { String($0) })

        guard !bWords.isEmpty else { return 0 }

        let intersection = aWords.intersection(bWords).count
        let wordScore = Double(intersection) / Double(bWords.count)

        let maxLen = max(a.count, b.count)
        guard maxLen > 0 else { return 0 }
        let dist = levenshtein(a, b)
        let charScore = 1.0 - Double(dist) / Double(maxLen)

        return wordScore * 0.6 + charScore * 0.4
    }

    private func levenshtein(_ a: String, _ b: String) -> Int {
        Self.levenshtein(a, b)
    }

    private static func levenshtein(_ a: String, _ b: String) -> Int {
        let aArr = Array(a)
        let bArr = Array(b)
        // 한쪽이 비면 1...0 범위가 되어 앱이 죽는다 — 거리는 다른 쪽 길이.
        guard !aArr.isEmpty, !bArr.isEmpty else { return max(aArr.count, bArr.count) }
        var dp = Array(0...bArr.count)

        for i in 1...aArr.count {
            var prev = dp[0]
            dp[0] = i
            for j in 1...bArr.count {
                let temp = dp[j]
                if aArr[i-1] == bArr[j-1] {
                    dp[j] = prev
                } else {
                    dp[j] = min(prev, dp[j], dp[j-1]) + 1
                }
                prev = temp
            }
        }
        return dp[bArr.count]
    }
}

enum SpeechError: Error {
    /// 녹음할 입력(마이크)을 열 수 없다
    case microphoneUnavailable
}

// MARK: - Voice

enum SpeechVoice {
    /// 그 언어에서 가장 좋은 목소리 (고음질 > 향상 > 기본).
    /// 품질이 같으면 시스템 기본 목소리를 쓴다 — 같은 '기본' 품질에 Eloquence(Eddy·Grandpa 등) 같은
    /// 기계음 목소리가 섞여 있어서, 품질만 보고 고르면 그쪽이 뽑혀 발음이 뭉개진다.
    static func best(for language: AppLanguage) -> AVSpeechSynthesisVoice? {
        best(code: language.speechCode)
    }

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

// MARK: - TTS Delegate

private final class ClipDelegate: NSObject, AVAudioPlayerDelegate {
    var onFinish: (() -> Void)?

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            onFinish?()
        }
    }
}

// MARK: - Voice clips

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

private class TTSDelegate: NSObject, AVSpeechSynthesizerDelegate {
    var onFinish: (() -> Void)?

    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            onFinish?()
        }
    }
}
