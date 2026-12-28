#!/usr/bin/env python3
"""기본 문장을 Google Cloud Text-to-Speech(Chirp 3: HD)로 한 번 읽혀 앱에 넣을 소리 파일로 만든다.

앱은 이 파일이 있는 문장은 파일을 틀고, 없는 문장(사용자가 쓴 문장 등)은 아이폰 목소리로 읽는다.
이미 만든 문장은 건너뛰므로 여러 번 돌려도 같은 글자를 두 번 쓰지 않는다.

    export GOOGLE_TTS_KEY=...                  # API 키. 레포에 적지 않는다
    scripts/make_voice_audio.py en --dry       # 몇 문장 · 몇 글자인지만 본다 (키 없이 된다)
    scripts/make_voice_audio.py en --limit 5   # 5문장만 만들어 들어 본다
    scripts/make_voice_audio.py en             # 영어 전부

결과: IndonesianSmallTalk/Resources/Voice/<목소리 언어 코드>/<문장 키>.mp3
문장 키는 문장 원문(UTF-8)의 SHA-1 앞 16자 — 앱(`VoiceClips`)이 같은 방법으로 찾는다.
"""
import argparse, base64, hashlib, json, os, re, sys, unicodedata, urllib.error, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, "IndonesianSmallTalk", "Resources", "Content")
OUT = os.path.join(ROOT, "IndonesianSmallTalk", "Resources", "Voice")
MODELS = os.path.join(ROOT, "IndonesianSmallTalk", "Models")

# 콘텐츠 언어 → (목소리 언어 코드 = AppLanguage.speechCode, 목소리 이름)
VOICES = {
    "en": ("en-US", "en-US-Chirp3-HD-Kore"),
    "id": ("id-ID", "id-ID-Chirp3-HD-Kore"),
    "ja": ("ja-JP", "ja-JP-Chirp3-HD-Kore"),
    "ko": ("ko-KR", "ko-KR-Chirp3-HD-Kore"),
    "es": ("es-ES", "es-ES-Chirp3-HD-Kore"),
    "zh-Hans": ("zh-CN", "cmn-CN-Chirp3-HD-Kore"),
}
# 한 번 돌릴 때 쓸 수 있는 글자 수. 무료 한도(월 100만 자)를 실수로 넘기지 않게 막는다.
MAX_CHARS_PER_RUN = 60_000


def key(text: str) -> str:
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:16]


def spoken(text: str) -> str:
    """앱의 SpeechManager.spokenText 와 같은 손질: 이모지 · 그림 기호만 뺀다."""
    kept = []
    for ch in text:
        cp = ord(ch)
        if cp in (0x200D,) or 0xFE00 <= cp <= 0xFE0F or 0x1F3FB <= cp <= 0x1F3FF:
            continue
        if unicodedata.category(ch) == "So" and cp >= 0x2000:
            continue
        if cp >= 0x1F000:  # 그림 글자 영역
            continue
        kept.append(ch)
    return " ".join("".join(kept).split()) or text


def sentences(lang: str) -> list[str]:
    data = json.load(open(os.path.join(CONTENT, f"situations.{lang}.json"), encoding="utf-8"))
    found: dict[str, None] = {}

    def walk(node):
        if isinstance(node, dict):
            if isinstance(node.get("text"), str):
                found.setdefault(node["text"])
            for value in node.values():
                walk(value)
        elif isinstance(node, list):
            for value in node:
                walk(value)

    walk(data["scenarios"])
    if lang == "id":
        for text in code_sentences():
            found.setdefault(text)
    return list(found)


STRING = r'"((?:[^"\\]|\\.)*)"'


def code_sentences() -> list[str]:
    """인도네시아어 스몰토크 · 하루 코스 문장. JSON 이 아니라 Swift 코드에 적혀 있다.
    빠뜨린 문장이 없는지는 앱 테스트(testEveryBuiltInLineHasAVoiceClip)가 본다."""
    talk = open(os.path.join(MODELS, "ConversationData.swift"), encoding="utf-8").read()
    course = open(os.path.join(MODELS, "JourneyData.swift"), encoding="utf-8").read()
    raw = re.findall(r"indonesian:\s*" + STRING, talk)
    # me("id", "문장", …) · other("id", "문장", …)
    raw += [m[1] for m in re.findall(r"\b(?:me|other)\(\s*" + STRING + r"\s*,\s*" + STRING, course)]
    out = []
    for text in raw:
        if re.search(r'\\[^"\\]', text):
            sys.exit(f"Swift 이스케이프를 풀 수 없다: {text}")
        out.append(text.replace('\\"', '"').replace("\\\\", "\\"))
    return out


def synthesize(text: str, code: str, voice: str, api_key: str) -> bytes:
    body = json.dumps({
        "input": {"text": text},
        "voice": {"languageCode": voice.split("-Chirp3")[0], "name": voice},
        "audioConfig": {"audioEncoding": "MP3"},
    }).encode("utf-8")
    request = urllib.request.Request(
        "https://texttospeech.googleapis.com/v1/text:synthesize",
        data=body,
        headers={"Content-Type": "application/json", "X-Goog-Api-Key": api_key},
    )
    with urllib.request.urlopen(request, timeout=60) as response:
        return base64.b64decode(json.load(response)["audioContent"])


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("lang", choices=sorted(VOICES))
    parser.add_argument("--dry", action="store_true", help="세기만 한다")
    parser.add_argument("--limit", type=int, help="앞에서 몇 문장만")
    parser.add_argument("--voice", help="목소리 이름을 바꿔 본다 (예: en-US-Chirp3-HD-Puck)")
    args = parser.parse_args()

    code, voice = VOICES[args.lang]
    voice = args.voice or voice
    folder = os.path.join(OUT, code)
    todo = [t for t in sentences(args.lang) if not os.path.exists(os.path.join(folder, key(t) + ".mp3"))]
    if args.limit:
        todo = todo[: args.limit]
    chars = sum(len(spoken(t)) for t in todo)
    print(f"{args.lang}: 만들 문장 {len(todo)}개 · {chars}자 · 목소리 {voice}")
    if args.dry or not todo:
        return 0
    if chars > MAX_CHARS_PER_RUN:
        print(f"한 번에 {MAX_CHARS_PER_RUN}자를 넘는다 — --limit 으로 나눠 돌린다", file=sys.stderr)
        return 1
    api_key = os.environ.get("GOOGLE_TTS_KEY")
    if not api_key:
        print("GOOGLE_TTS_KEY 가 없다", file=sys.stderr)
        return 1

    os.makedirs(folder, exist_ok=True)
    for index, text in enumerate(todo, 1):
        try:
            audio = synthesize(spoken(text), code, voice, api_key)
        except urllib.error.HTTPError as error:
            print(f"멈춤 ({index - 1}개 만듦): {error.code} {error.read().decode('utf-8', 'replace')[:400]}", file=sys.stderr)
            return 1
        with open(os.path.join(folder, key(text) + ".mp3"), "wb") as out:
            out.write(audio)
        print(f"── {index}/{len(todo)} {text[:50]}")
    print(f"끝: {folder}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
