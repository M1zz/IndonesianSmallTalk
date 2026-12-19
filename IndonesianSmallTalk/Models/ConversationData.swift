import Foundation

// MARK: - All Scenarios

struct ConversationData {
    static let allScenarios: [ConversationScenario] = [
        scenarioMorning,
        scenarioWeather,
        scenarioCafe,
        scenarioWork,
        scenarioRestoran
    ]
}

// ─────────────────────────────────────────────────
// MARK: Scenario 1: Sapaan Pagi (아침 인사)
// ─────────────────────────────────────────────────
extension ConversationData {
    static let scenarioMorning = ConversationScenario(
        title: "Sapaan Pagi",
        titleKo: "아침 인사",
        description: "Berlatih percakapan ringan di pagi hari",
        emoji: "🌅",
        root: ConversationNode(
            id: "m_root",
            speaker: .me,
            indonesian: "Selamat pagi! 😊",
            korean: "좋은 아침이에요!",
            romanization: "Se-la-mat pa-gi",
            polarity: .neutral,
            coachTip: CoachTip(
                label: "오프닝 전략",
                tip: "'Selamat pagi'는 누구도 거절할 수 없는 인사예요. 짧고 밝게 말하면 상대가 편안해져요.",
                why: "스몰토크의 첫 문장은 대답하기 쉬워야 해요."
            ),
            children: [
                // ── A: Cuaca bagus
                ConversationNode(
                    id: "m_a",
                    speaker: .other,
                    indonesian: "Selamat pagi! Cuacanya bagus ya hari ini? ☀️",
                    korean: "좋은 아침! 오늘 날씨 좋죠?",
                    romanization: "Cua-ca-nya ba-gus ya ha-ri i-ni",
                    polarity: .positive,
                    coachTip: CoachTip(
                        label: "날씨 이야기",
                        tip: "날씨는 가장 안전한 스몰토크 주제예요. 모두가 같은 날씨를 겪으니까요.",
                        why: "함께 겪는 경험은 금세 편안함을 만들어요."
                    ),
                    children: [
                        ConversationNode(
                            id: "m_a1",
                            speaker: .me,
                            indonesian: "Iya, cuacanya cerah sekali! Bikin semangat 🌿",
                            korean: "맞아요! 정말 맑아서 기분이 좋아요",
                            romanization: "I-ya, cua-ca-nya ce-rah se-ka-li",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "공감 + 감정 더하기",
                                tip: "맞장구친 뒤 내 감정을 덧붙이면 대화가 더 생생해져요.",
                                why: "감정을 표현하면 정서적으로 가까워져요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "m_a1a",
                                    speaker: .other,
                                    indonesian: "Mau jalan-jalan siang nanti? 🚶",
                                    korean: "점심에 산책할래요?",
                                    romanization: "Mau ja-lan-ja-lan si-ang na-nti",
                                    polarity: .positive,
                                    coachTip: CoachTip(
                                        label: "함께하자는 제안",
                                        tip: "누군가 함께 뭔가 하자고 제안하면, 관계를 맺고 싶다는 신호예요.",
                                        why: "긍정적으로 답하면 관계가 더 단단해져요."
                                    ),
                                    children: [
                                        ConversationNode(
                                            id: "m_a1a1",
                                            speaker: .me,
                                            indonesian: "Boleh! Jam satu siang gimana? 😊",
                                            korean: "좋아요! 1시 어때요?",
                                            romanization: "Bo-leh! Jam sa-tu si-ang gi-ma-na",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "수락 + 시간 정하기",
                                                tip: "바로 시간을 말하면 진심이 느껴지고 실제로 만날 가능성도 높아져요.",
                                                why: "'Boleh'만으로는 부족해요. 구체적인 다음 단계가 필요해요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "m_a1a2",
                                            speaker: .me,
                                            indonesian: "Hari ini ada acara. Minggu depan yuk!",
                                            korean: "오늘은 일정이 있어요. 다음 주에 해요!",
                                            romanization: "Ha-ri i-ni a-da a-ca-ra",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "우아하게 거절하기",
                                                tip: "거절 = 'Sekarang tidak bisa' + '대안 + 다음을 기약하는 마음'. 세 가지가 모두 있어야 관계가 따뜻하게 유지돼요.",
                                                why: "대안 없는 거절은 차갑게 느껴지고 대화를 닫아 버려요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "m_a1b",
                                    speaker: .other,
                                    indonesian: "Pengen juga, tapi hari ini sibuk banget 😅",
                                    korean: "저도 그러고 싶은데 오늘 너무 바빠요",
                                    romanization: "Pe-ngen ju-ga, ta-pi ha-ri i-ni si-buk",
                                    polarity: .negative,
                                    coachTip: CoachTip(
                                        label: "거절 받아들이기",
                                        tip: "상대가 바쁘다고 하면 실망 대신 가벼운 공감으로 답하세요.",
                                        why: "거절을 품위 있게 받아들이는 것도 중요한 스몰토크 기술이에요."
                                    ),
                                    children: [
                                        ConversationNode(
                                            id: "m_a1b1",
                                            speaker: .me,
                                            indonesian: "Jalan 15 menit saja juga sudah beda rasanya! 💪",
                                            korean: "15분만 걸어도 기분이 달라져요!",
                                            romanization: "Ja-lan li-ma be-las me-nit sa-ja",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "긍정적으로 관점 바꾸기",
                                                tip: "하기 어려운 일의 '작은 버전'을 제안하면 부담 없이 희망을 줄 수 있어요.",
                                                why: "가벼운 제안은 강요가 아니라 응원처럼 느껴져요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "m_a1b2",
                                            speaker: .me,
                                            indonesian: "Iya, kesibukan sudah jadi keseharian ya... 😔",
                                            korean: "맞아요, 바쁜 게 일상이 됐죠",
                                            romanization: "I-ya, ke-si-bu-kan su-dah ja-di ke-se-ha-ri-an",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "공통점으로 공감하기",
                                                tip: "'Saya juga merasakan hal yang sama'라는 말은 상대가 혼자가 아니라고 느끼게 해요.",
                                                why: "때로는 해결책 없는 공감이 더 필요해요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "m_a2",
                            speaker: .me,
                            indonesian: "Iya! Jadi semangat mau kerja 💼",
                            korean: "맞아요! 일하고 싶은 기분이 들어요",
                            romanization: "I-ya! Ja-di se-ma-ngat mau ker-ja",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "날씨를 활동과 연결하기",
                                tip: "날씨를 일상 활동과 연결하면 대화가 자연스럽고 와닿아요.",
                                why: "실제 생활과 닿아 있는 대화가 더 오래 기억돼요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "m_a2a",
                                    speaker: .other,
                                    indonesian: "Wah, keren! Semangat ya hari ini! 😄",
                                    korean: "대단해요! 오늘 파이팅이에요!",
                                    romanization: "Wah, ke-ren! Se-ma-ngat ya",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "m_a2a1",
                                            speaker: .me,
                                            indonesian: "Makasih! Kamu juga semangat ya! ✨",
                                            korean: "감사해요! 당신도 파이팅!",
                                            romanization: "Ma-ka-sih! Ka-mu ju-ga se-ma-ngat ya",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "활기로 화답하기",
                                                tip: "활기에는 활기로 답하면 함께 긍정적인 에너지가 생겨요.",
                                                why: "서로 기운을 북돋우면 관계가 더 가까워져요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "m_a2a2",
                                            speaker: .me,
                                            indonesian: "Hehe, semoga saja tahan sampai sore 😅",
                                            korean: "ㅎㅎ 저녁까지 버텼으면 좋겠어요",
                                            romanization: "He-he, se-mo-ga sa-ja ta-han sam-pai so-re",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "가벼운 유머",
                                                tip: "나 자신에 대한 작은 유머는 진솔하게 느껴지고 상대가 쉽게 다가오게 해요.",
                                                why: "가벼운 유머는 분위기를 풀고 친밀감을 만들어요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "m_a2b",
                                    speaker: .other,
                                    indonesian: "Cuaca memang pengaruh banget ya ke mood 🌤️",
                                    korean: "날씨가 정말 기분에 영향을 주죠",
                                    romanization: "Cua-ca me-mang pe-nga-ruh ba-nget ke mood",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "m_a2b1",
                                            speaker: .me,
                                            indonesian: "Banget! Kalau mendung, saya malah mager 😄",
                                            korean: "완전요! 흐린 날엔 집에 있고 싶어요",
                                            romanization: "Ba-nget! Ka-lau men-dung, sa-ya ma-las",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "내 경험 나누기",
                                                tip: "구체적인 경험을 이야기하면 대화가 더 다채롭고 기억에 남아요.",
                                                why: "개인적인 이야기는 단순한 맞장구보다 더 흥미로워요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "m_a2b2",
                                            speaker: .me,
                                            indonesian: "Makanya cuaca sekarang bikin males juga kadang...",
                                            korean: "그래서 날씨가 안 좋으면 귀찮아지기도 해요",
                                            romanization: "Ma-ka-nya cua-ca se-ka-rang bi-kin ma-les",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "감정에 솔직하기",
                                                tip: "부정적인 감정을 솔직하게 인정하는 편이 늘 긍정적인 척하는 것보다 진솔하게 느껴져요.",
                                                why: "감정에 솔직하면 신뢰가 생겨요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                ),

                // ── B: Ngantuk / Lelah
                ConversationNode(
                    id: "m_b",
                    speaker: .other,
                    indonesian: "Pagi... ngantuk banget, belum ngopi 😴",
                    korean: "아침... 너무 졸려요, 아직 커피도 못 마셨어요",
                    romanization: "Pa-gi... nga-ntuk ba-nget, be-lum ngo-pi",
                    polarity: .negative,
                    coachTip: CoachTip(
                        label: "피곤하다는 말에 답하기",
                        tip: "상대가 피곤하다고 하면 바로 공감해 주는 것이 가장 중요해요.",
                        why: "공감하는 답은 빠르게 신뢰를 쌓아요."
                    ),
                    children: [
                        ConversationNode(
                            id: "m_b1",
                            speaker: .me,
                            indonesian: "Sama! Kopi yuk, saya traktir ☕",
                            korean: "저도요! 커피 마셔요, 제가 살게요",
                            romanization: "Sa-ma! Ko-pi yuk, sa-ya trak-tir",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "작지만 의미 있는 제안",
                                tip: "커피를 사겠다고 하는 건 말뿐 아니라 행동으로 공감을 표현하는 방법이에요.",
                                why: "작은 행동이 큰 인상을 남겨요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "m_b1a",
                                    speaker: .other,
                                    indonesian: "Serius? Makasih banget! Kamu baik banget 😊",
                                    korean: "진짜요? 감사해요! 정말 친절하세요",
                                    romanization: "Se-ri-us? Ma-ka-sih ba-nget! Ka-mu ba-ik",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "m_b1a1",
                                            speaker: .me,
                                            indonesian: "Sama-sama! Semoga harinya lebih menyenangkan 😊",
                                            korean: "별말씀을요! 오늘 하루도 좋은 하루 되세요",
                                            romanization: "Sa-ma-sa-ma! Se-mo-ga ha-ri-nya le-bih me-nye-na-ngkan",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "좋은 바람으로 마무리하기",
                                                tip: "좋은 바람이나 기원으로 끝맺으면 오래가는 따뜻한 인상을 남겨요.",
                                                why: "좋은 마무리는 다시 이야기하고 싶게 만들어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "m_b1a2",
                                            speaker: .me,
                                            indonesian: "Hehe, sesama yang ngantuk harus saling bantu 😄",
                                            korean: "ㅎㅎ 졸린 사람들끼리 서로 도와야죠",
                                            romanization: "He-he, se-sa-ma yang nga-ntuk ha-rus sa-ling ban-tu",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "동병상련 유머",
                                                tip: "'kita senasib'이라는 느낌을 주는 유머는 강한 동질감을 만들어요.",
                                                why: "함께 웃으면 진지한 말보다 더 빨리 어색함이 풀려요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "m_b1b",
                                    speaker: .other,
                                    indonesian: "Aduh, jangan repot-repot deh... 😅",
                                    korean: "어머, 신경 쓰지 않아도 돼요...",
                                    romanization: "A-duh, ja-ngan re-pot-re-pot deh",
                                    polarity: .negative,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "m_b1b1",
                                            speaker: .me,
                                            indonesian: "Gak repot sama sekali! Yuk sekalian 😊",
                                            korean: "전혀 번거롭지 않아요! 같이 가요",
                                            romanization: "Gak re-pot sa-ma se-ka-li! Yuk se-ka-li-an",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "제안 다시 권하기",
                                                tip: "제안을 정중하게 거절당하면, 전혀 부담이 아니라고 다시 강조해 보세요.",
                                                why: "진심을 한 번 더 보여 주면 제안을 받아들이기 쉬워져요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "m_b1b2",
                                            speaker: .me,
                                            indonesian: "Oh oke, lain kali ya kalau mau 😊",
                                            korean: "아, 알겠어요. 다음에 원하시면요",
                                            romanization: "Oh o-ke, la-in ka-li ya ka-lau mau",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "거절을 너그럽게 받아들이기",
                                                tip: "웃으며 거절을 받아들이고 다음 기회를 열어 두면 사회적으로 성숙해 보여요.",
                                                why: "강요하지 않는 것은 상대의 경계를 존중하는 방법이에요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "m_b2",
                            speaker: .me,
                            indonesian: "Aduh, saya juga! Kantuk banget pagi ini 😩",
                            korean: "어머, 저도요! 오늘 아침 너무 졸려요",
                            romanization: "A-duh, sa-ya ju-ga! Kan-tuk ba-nget",
                            polarity: .negative,
                            coachTip: CoachTip(
                                label: "바로 공감하기",
                                tip: "'Saya juga'는 동질감을 만드는 가장 빠른 대답이에요.",
                                why: "같은 처지라는 것만으로 사람 사이의 거리가 사라져요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "m_b2a",
                                    speaker: .other,
                                    indonesian: "Haha, kita senasib! Kopi yuk 😄",
                                    korean: "ㅎㅎ 우리 같은 처지네요! 커피 마셔요",
                                    romanization: "Ha-ha, ki-ta se-na-sib! Ko-pi yuk",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "m_b2a1",
                                            speaker: .me,
                                            indonesian: "Yuk! Kopi pagi terbaik itu bareng-bareng ☕",
                                            korean: "좋아요! 같이 마시는 아침 커피가 최고죠",
                                            romanization: "Yuk! Ko-pi pa-gi ter-ba-ik i-tu ba-reng-ba-reng",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "함께한 경험 끌어올리기",
                                                tip: "함께한 경험을 'yang terbaik'이라고 표현하면 그 순간이 특별하게 느껴져요.",
                                                why: "'bersama'라는 말은 강한 정서적 유대를 만들어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "m_b2a2",
                                            speaker: .me,
                                            indonesian: "Wah, kopi malah bikin deg-degan. Teh aja deh 😅",
                                            korean: "어, 저는 커피 마시면 두근거려요. 차 마실게요",
                                            romanization: "Wah, ko-pi ma-lah bi-kin deg-de-gan. Teh a-ja deh",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "취향에 솔직하기",
                                                tip: "다른 취향을 솔직하게 말하면 진솔한 성격이 드러나요.",
                                                why: "개인 취향에 솔직하면 대화가 더 개인적으로 바뀌어요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "m_b2b",
                                    speaker: .other,
                                    indonesian: "Kayaknya kita butuh liburan deh... 😔",
                                    korean: "우리 둘 다 휴가가 필요한 것 같아요",
                                    romanization: "Ka-ya-knya ki-ta bu-tuh li-bu-ran deh",
                                    polarity: .negative,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "m_b2b1",
                                            speaker: .me,
                                            indonesian: "Setuju banget! Kapan ya kita liburan? 🏖️",
                                            korean: "완전 동의해요! 언제 우리 여행가요?",
                                            romanization: "Se-tu-ju ba-nget! Ka-pan ya ki-ta li-bu-ran",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "공감 + 계획 제안",
                                                tip: "불평을 긍정적인 계획으로 바꾸면 두 사람 모두 기분이 좋아져요.",
                                                why: "앞으로의 계획은 기다릴 거리를 만들어 줘요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "m_b2b2",
                                            speaker: .me,
                                            indonesian: "Iya sih... tapi kapan ada waktunya ya 😓",
                                            korean: "그러게요... 근데 언제 시간이 날지",
                                            romanization: "I-ya sih... ta-pi ka-pan a-da wak-tu-nya ya",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "함께 겪는 어려움 인정하기",
                                                tip: "같은 어려움을 인정하면 연대감이 생겨요. 늘 긍정적으로 생각할 필요는 없어요.",
                                                why: "서로 인정하는 현실이 억지 낙관보다 더 의미 있어요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                )
            ]
        ),
        difficulty: .beginner
    )
}

// ─────────────────────────────────────────────────
// MARK: Scenario 2: Obrolan Cuaca (날씨 이야기)
// ─────────────────────────────────────────────────
extension ConversationData {
    static let scenarioWeather = ConversationScenario(
        title: "Obrolan Cuaca",
        titleKo: "날씨 이야기",
        description: "Percakapan sehari-hari tentang cuaca",
        emoji: "🌦️",
        root: ConversationNode(
            id: "w_root",
            speaker: .me,
            indonesian: "Panas banget ya hari ini! 🥵",
            korean: "오늘 정말 덥네요!",
            romanization: "Pa-nas ba-nget ya ha-ri i-ni",
            polarity: .neutral,
            coachTip: CoachTip(
                label: "날씨 사실로 시작하기",
                tip: "'panas banget'처럼 구체적인 날씨 이야기가 그냥 'hai'보다 효과적이에요.",
                why: "구체적인 사실은 대답하기 쉬워요."
            ),
            children: [
                ConversationNode(
                    id: "w_a",
                    speaker: .other,
                    indonesian: "Iya! Tadi mau keluar, balik lagi masuk 😅",
                    korean: "맞아요! 나가려다가 다시 들어왔어요",
                    romanization: "I-ya! Ta-di mau ke-lu-ar, ba-lik la-gi ma-suk",
                    polarity: .negative,
                    coachTip: CoachTip(
                        label: "공감 가는 이야기",
                        tip: "짧고 재미있으며 공감 가는 이야기는 금세 친밀감을 만들어요.",
                        why: "떠올릴 수 있는 경험이 함께 웃게 해요."
                    ),
                    children: [
                        ConversationNode(
                            id: "w_a1",
                            speaker: .me,
                            indonesian: "Hahaha bener banget! Saya juga nunda keluar 😂",
                            korean: "ㅎㅎㅎ 맞아요! 저도 나가는 걸 미뤘어요",
                            romanization: "Ha-ha-ha be-ner ba-nget! Sa-ya ju-ga nun-da ke-lu-ar",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "함께 웃기",
                                tip: "같은 경험을 두고 함께 웃는 것이 가장 빠르게 가까워지는 방법이에요.",
                                why: "함께 웃으면 몇 초 만에 사람 사이의 거리가 사라져요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "w_a1a",
                                    speaker: .other,
                                    indonesian: "Saya mau minum es dulu ah, kamu mau? 🧊",
                                    korean: "저 시원한 음료 마시려고요, 같이 마실래요?",
                                    romanization: "Sa-ya mau mi-num es du-lu ah, ka-mu mau",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "w_a1a1",
                                            speaker: .me,
                                            indonesian: "Mau banget! Es teh manis dong 🧋",
                                            korean: "너무 마시고 싶어요! 달달한 아이스티 주세요",
                                            romanization: "Mau ba-nget! Es teh ma-nis dong",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "반갑게 수락하기",
                                                tip: "제안을 반갑게 받아들이며 구체적인 취향을 말하면 적극적인 마음이 드러나요.",
                                                why: "구체적으로 말하면 그냥 예의상이 아니라 정말 원한다는 게 보여요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "w_a1a2",
                                            speaker: .me,
                                            indonesian: "Makasih, lagi diet gula soalnya 😅",
                                            korean: "감사해요, 요즘 당 조절 중이라서요",
                                            romanization: "Ma-ka-sih, la-gi di-et gu-la so-al-nya",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "개인적인 이유로 거절하기",
                                                tip: "거절할 때 개인적인 이유를 말하면 더 따뜻하고 상대가 서운하지 않아요.",
                                                why: "개인적인 이유가 있으면 그냥 싫은 게 아니라 솔직한 거절로 느껴져요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "w_a1b",
                                    speaker: .other,
                                    indonesian: "Untung kantor dingin ya, AC-nya nyaman 😌",
                                    korean: "다행히 사무실은 시원해요, 에어컨이 좋아요",
                                    romanization: "Un-tung kan-tor di-ngin ya, AC-nya nya-man",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "w_a1b1",
                                            speaker: .me,
                                            indonesian: "Betul! Ini yang bikin betah di kantor 😄",
                                            korean: "맞아요! 이게 사무실에 있고 싶은 이유예요",
                                            romanization: "Be-tul! I-ni yang bi-kin be-tah di kan-tor",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "새로운 관점 더하기",
                                                tip: "같은 주제에 새로운 관점을 더하면 대화가 풍성해져요.",
                                                why: "신선한 관점이 있으면 대화가 막히지 않아요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "w_a1b2",
                                            speaker: .me,
                                            indonesian: "Iya sih, tapi AC-nya kadang terlalu dingin juga 🥶",
                                            korean: "맞긴 한데, 에어컨이 너무 세게 나올 때도 있어요",
                                            romanization: "I-ya sih, ta-pi AC-nya ka-dang ter-la-lu di-ngin",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "공감하되 다른 결 더하기",
                                                tip: "일부만 동의하고 다른 결을 덧붙이면 무조건 맞장구가 아니라 생각하며 듣고 있다는 게 보여요.",
                                                why: "솔직한 대화가 계속 동의만 하는 대화보다 더 흥미로워요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "w_a2",
                            speaker: .me,
                            indonesian: "Beneran, panas gini bikin mood langsung drop 😩",
                            korean: "진짜, 이렇게 더우면 기분이 바로 내려가요",
                            romanization: "Be-ne-ran, pa-nas gi-ni bi-kin mood lang-sung drop",
                            polarity: .negative,
                            coachTip: CoachTip(
                                label: "감정적 영향 말하기",
                                tip: "날씨를 감정과 연결하면 대화가 더 개인적이고 대답하기 쉬워져요.",
                                why: "감정은 더 깊은 대화로 가는 가장 좋은 다리예요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "w_a2a",
                                    speaker: .other,
                                    indonesian: "Setuju! Tapi anehnya saya malah lapar kalau panas 😂",
                                    korean: "동의해요! 근데 이상하게 더우면 배가 더 고파요",
                                    romanization: "Se-tu-ju! Ta-pi a-neh-nya sa-ya ma-lah la-par",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "w_a2a1",
                                            speaker: .me,
                                            indonesian: "Haha, sama! Makan siang yuk sekalian? 🍜",
                                            korean: "ㅎㅎ 저도요! 점심 같이 먹을까요?",
                                            romanization: "Ha-ha, sa-ma! Ma-kan si-ang yuk se-ka-li-an",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "공통점을 다리로 쓰기",
                                                tip: "공통점(둘 다 배고픔)을 찾아 함께하자는 제안으로 바꾸는 것은 강력한 스몰토크 기술이에요.",
                                                why: "공통점에서 제안으로 넘어가는 흐름은 아주 자연스러워요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "w_a2a2",
                                            speaker: .me,
                                            indonesian: "Haha serius? Saya malah hilang nafsu makan 😅",
                                            korean: "ㅎㅎ 진짜요? 저는 오히려 식욕이 없어져요",
                                            romanization: "Ha-ha se-ri-us? Sa-ya ma-lah hi-lang naf-su ma-kan",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "흥미로운 차이",
                                                tip: "반응이 다르다는 걸 유머로 표현하면, 의견이 달라도 대화가 즐거울 수 있다는 걸 보여 줘요.",
                                                why: "웃으며 전하는 다른 의견은 오히려 대화를 풍성하게 해요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "w_a2b",
                                    speaker: .other,
                                    indonesian: "Iya, saya juga. Pengen hujan deras sekalian 🌧️",
                                    korean: "맞아요, 저도요. 차라리 비가 왔으면 좋겠어요",
                                    romanization: "I-ya, sa-ya ju-ga. Pe-ngen hu-jan de-ras se-ka-li-an",
                                    polarity: .negative,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "w_a2b1",
                                            speaker: .me,
                                            indonesian: "Nah iya! Hujan deras trus minum teh hangat 🍵",
                                            korean: "맞아요! 비 오면서 따뜻한 차 마시는 거요",
                                            romanization: "Nah i-ya! Hu-jan de-ras trus mi-num teh hang-at",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "솔깃한 장면 그리기",
                                                tip: "즐거운 장면을 그려 주면 상대도 함께 상상하며 즐거워져요.",
                                                why: "함께 하는 상상은 정서적 친밀감을 만들어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "w_a2b2",
                                            speaker: .me,
                                            indonesian: "Hmm, tapi kalau hujan macet juga sih 😅",
                                            korean: "음, 근데 비 오면 차도 막히죠",
                                            romanization: "Hmm, ta-pi ka-lau hu-jan ma-cet ju-ga sih",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "재치 있는 현실 감각",
                                                tip: "현실적인 결과를 가볍게 덧붙이면 비판적이면서도 유쾌한 생각이 드러나요.",
                                                why: "무겁지 않은 현실 감각은 똑똑한 유머처럼 느껴져요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                ),
                ConversationNode(
                    id: "w_b",
                    speaker: .other,
                    indonesian: "Katanya besok hujan ya? Kamu udah siap? 🌂",
                    korean: "내일 비 온다고 하더라고요. 준비됐어요?",
                    romanization: "Ka-ta-nya be-sok hu-jan ya? Ka-mu u-dah si-ap",
                    polarity: .positive,
                    coachTip: CoachTip(
                        label: "정보 + 질문",
                        tip: "정보를 준 뒤 바로 질문하면 대답을 끌어내는 대화를 효과적으로 열 수 있어요.",
                        why: "바로 묻는 질문은 상대가 대답하기 쉽게 해 줘요."
                    ),
                    children: [
                        ConversationNode(
                            id: "w_b1",
                            speaker: .me,
                            indonesian: "Oh ya? Bagus dong! Panas terus ini 😅",
                            korean: "그래요? 잘 됐다! 너무 더웠으니까요",
                            romanization: "Oh ya? Ba-gus dong! Pa-nas te-rus i-ni",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "소식에 긍정적으로 답하기",
                                tip: "'bagus dong'처럼 긍정적인 관점으로 답하면 대화에 활기가 생겨요.",
                                why: "가벼운 낙관은 사람들이 나와 이야기하고 싶게 만들어요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "w_b1a",
                                    speaker: .other,
                                    indonesian: "Iya, udah lama gak hujan! Enak buat tidur 😴",
                                    korean: "맞아요, 비가 오래 안 왔었죠! 자기 좋겠어요",
                                    romanization: "I-ya, u-dah la-ma gak hu-jan! E-nak bu-at ti-dur",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "w_b1a1",
                                            speaker: .me,
                                            indonesian: "Beneran! Tidur hujan-hujanan terbaik 🌧️😴",
                                            korean: "진짜요! 비 오는 날 자는 게 최고예요",
                                            romanization: "Be-ne-ran! Ti-dur hu-jan-hu-ja-nan ter-ba-ik",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "최상급으로 강조하기",
                                                tip: "'terbaik'이라는 말을 쓰면 동의가 더 강해지고 긍정적인 에너지가 더해져요.",
                                                why: "최상급 표현은 더 인상적인 감정의 순간을 만들어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "w_b1a2",
                                            speaker: .me,
                                            indonesian: "Enak sih, tapi kalau kerja WFO tetap susah 😅",
                                            korean: "좋긴 한데, 출근해야 하면 힘들죠",
                                            romanization: "E-nak sih, ta-pi ka-lau ker-ja WFO te-tap su-sah",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "현실적인 결 더하기",
                                                tip: "현실적인 면을 덧붙이면 두루 생각하고 있다는 게 보여요.",
                                                why: "결이 있는 의견은 단순한 찬반보다 더 흥미로워요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "w_b1b",
                                    speaker: .other,
                                    indonesian: "Payung kamu mana? Jangan sampai basah kuyup 😄",
                                    korean: "우산 어디 있어요? 흠뻑 젖으면 안 되죠",
                                    romanization: "Pa-yung ka-mu ma-na? Ja-ngan sam-pai ba-sah ku-yup",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "w_b1b1",
                                            speaker: .me,
                                            indonesian: "Udah siap! Payung saya selalu standby 😄",
                                            korean: "준비됐어요! 우산은 항상 대기 중이에요",
                                            romanization: "U-dah si-ap! Pa-yung sa-ya se-la-lu stand-by",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "준비된 모습 보이기",
                                                tip: "준비되어 있고 꼼꼼하다는 걸 보여 주면 좋은 인상을 남겨요.",
                                                why: "준비된 모습은 책임감과 자립심을 보여 줘요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "w_b1b2",
                                            speaker: .me,
                                            indonesian: "Aduh, payung saya selalu ketinggalan... 😅",
                                            korean: "어머, 저는 항상 우산을 두고 와요...",
                                            romanization: "A-duh, pa-yung sa-ya se-la-lu ke-ting-ga-lan",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "약점을 유머로 인정하기",
                                                tip: "'aduh'라고 실감 나게 말하며 내 약점을 인정하면 재미있고 공감을 얻어요.",
                                                why: "솔직하게 인정한 약점은 사람들이 나를 더 가깝게 느끼게 해요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "w_b2",
                            speaker: .me,
                            indonesian: "Aduh, belum! Payung saya entah di mana... 😅",
                            korean: "어머, 아직요! 우산이 어디 있는지...",
                            romanization: "A-duh, be-lum! Pa-yung sa-ya en-tah di ma-na",
                            polarity: .negative,
                            coachTip: CoachTip(
                                label: "솔직 + 표현력",
                                tip: "'entah di mana'처럼 표현력 있는 솔직함이 딱딱한 대답보다 진솔하게 느껴져요.",
                                why: "자연스러운 자기표현이 대화를 생생하게 만들어요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "w_b2a",
                                    speaker: .other,
                                    indonesian: "Haha, mau minjem payung saya? Saya bawa dua 😄",
                                    korean: "ㅎㅎ 제 우산 빌려드릴까요? 두 개 가져왔어요",
                                    romanization: "Ha-ha, mau min-jem pa-yung sa-ya? Sa-ya ba-wa dua",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "w_b2a1",
                                            speaker: .me,
                                            indonesian: "Wah serius? Makasih banget kamu baik! 😊",
                                            korean: "진짜요? 정말 감사해요, 친절하시네요!",
                                            romanization: "Wah se-ri-us? Ma-ka-sih ba-nget ka-mu ba-ik",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "호의를 진심으로 받기",
                                                tip: "진심 어린 고마움을 표현하면 호의를 베푼 사람이 존중받는다고 느껴요.",
                                                why: "진심 어린 감사는 관계를 더 가깝게 해요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "w_b2a2",
                                            speaker: .me,
                                            indonesian: "Makasih, tapi gak mau ngerepotin... 😅",
                                            korean: "감사해요, 근데 폐 끼치기 싫어요...",
                                            romanization: "Ma-ka-sih, ta-pi gak mau nge-re-po-tin",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "정중하게 거절하기",
                                                tip: "'tidak mau merepotkan'이라는 이유로 거절하면, 제안을 거절하면서도 상대를 배려한다는 게 보여요.",
                                                why: "정중한 거절은 양쪽의 체면을 지켜 줘요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "w_b2b",
                                    speaker: .other,
                                    indonesian: "Haha payung saya juga sering ilang! 😂",
                                    korean: "ㅎㅎ 저도 우산 자주 잃어버려요!",
                                    romanization: "Ha-ha pa-yung sa-ya ju-ga se-ring i-lang",
                                    polarity: .negative,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "w_b2b1",
                                            speaker: .me,
                                            indonesian: "Haha kita sama! Mungkin payung punya nyawa 😂",
                                            korean: "ㅎㅎ 우리 같네요! 우산이 살아있나봐요",
                                            romanization: "Ha-ha ki-ta sa-ma! Mung-kin pa-yung pu-nya nya-wa",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "상상력 넘치는 유머",
                                                tip: "'payung punya nyawa' 같은 상상력 넘치는 유머는 창의성을 보여 주고 대화를 아주 즐겁게 만들어요.",
                                                why: "신선하고 독창적인 유머는 오래 기억에 남아요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "w_b2b2",
                                            speaker: .me,
                                            indonesian: "Haha iya, kita tim pelupa juga ternyata 😅",
                                            korean: "ㅎㅎ 맞아요, 우리 둘 다 건망증 팀이네요",
                                            romanization: "Ha-ha i-ya, ki-ta tim pe-lu-pa ju-ga ter-nya-ta",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "함께하는 정체성 만들기",
                                                tip: "'kita tim pelupa'라고 부르면 재미있는 공동의 정체성이 생기고 관계가 가까워져요.",
                                                why: "작더라도 함께하는 정체성은 동질감을 만들어요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                )
            ]
        ),
        difficulty: .beginner
    )
}

// ─────────────────────────────────────────────────
// MARK: Scenario 3: Di Kafe (카페에서)
// ─────────────────────────────────────────────────
extension ConversationData {
    static let scenarioCafe = ConversationScenario(
        title: "Di Kafe",
        titleKo: "카페에서",
        description: "Percakapan santai di kafe",
        emoji: "☕",
        root: ConversationNode(
            id: "c_root",
            speaker: .me,
            indonesian: "Eh, kamu juga suka kafe ini? ☕",
            korean: "어, 당신도 이 카페 좋아해요?",
            romanization: "Eh, ka-mu ju-ga su-ka ka-fe i-ni",
            polarity: .neutral,
            coachTip: CoachTip(
                label: "자연스러운 시작",
                tip: "'Eh'로 말을 걸면 즉흥적이고 자연스러워서 너무 격식 차린 느낌이 들지 않아요.",
                why: "자연스러운 시작은 상대의 경계심을 낮춰요."
            ),
            children: [
                ConversationNode(
                    id: "c_a",
                    speaker: .other,
                    indonesian: "Iya! Kopinya enak banget di sini 😍",
                    korean: "네! 여기 커피가 정말 맛있어요",
                    romanization: "I-ya! Ko-pi-nya e-nak ba-nget di si-ni",
                    polarity: .positive,
                    coachTip: nil,
                    children: [
                        ConversationNode(
                            id: "c_a1",
                            speaker: .me,
                            indonesian: "Bener! Kamu biasanya pesan apa? ☕",
                            korean: "맞아요! 보통 뭐 주문해요?",
                            romanization: "Be-ner! Ka-mu bi-a-sa-nya pe-san a-pa",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "취향 묻기",
                                tip: "좋아하는 음료를 물으면 가볍지만 개인적인 주제가 열려요.",
                                why: "개인 취향은 대답하기 쉽고 더 깊은 이야기로 이어져요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "c_a1a",
                                    speaker: .other,
                                    indonesian: "Cappuccino-nya! Busanya tebal banget 🎂",
                                    korean: "카푸치노요! 거품이 엄청 두꺼워요",
                                    romanization: "Cap-puc-ci-no-nya! Bu-sa-nya te-bal ba-nget",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "c_a1a1",
                                            speaker: .me,
                                            indonesian: "Wah, saya belum coba! Enak ya? 😮",
                                            korean: "와, 저는 아직 안 먹어봤어요! 맛있어요?",
                                            romanization: "Wah, sa-ya be-lum co-ba! E-nak ya",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "호기심 보이기",
                                                tip: "아직 안 해 봤다고 인정하고 호기심을 보이면 즐거운 추천으로 이어져요.",
                                                why: "진심 어린 호기심은 사람들이 기꺼이 이야기를 나누게 해요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "c_a1a2",
                                            speaker: .me,
                                            indonesian: "Saya lebih suka americano, kopi murni 😄",
                                            korean: "저는 아메리카노를 더 좋아해요, 순수한 커피",
                                            romanization: "Sa-ya le-bih su-ka a-me-ri-ca-no, ko-pi mur-ni",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "다른 취향 말하기",
                                                tip: "다른 취향을 자신 있게 말하면 이야기해 볼 만한 흥미로운 대비가 생겨요.",
                                                why: "취향의 차이가 재미있는 이야기의 시작이 될 수 있어요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "c_a1b",
                                    speaker: .other,
                                    indonesian: "Tergantung mood, kadang es kopi, kadang matcha 🍵",
                                    korean: "기분에 따라 달라요, 가끔 아이스 커피, 가끔 말차",
                                    romanization: "Ter-gan-tung mood, ka-dang es ko-pi, ka-dang mat-cha",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "c_a1b1",
                                            speaker: .me,
                                            indonesian: "Ooh, kamu mood drinker! Saya juga begitu 😄",
                                            korean: "오, 기분에 따라 마시는군요! 저도 그래요",
                                            romanization: "Ooh, ka-mu mood drin-ker! Sa-ya ju-ga be-gi-tu",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "함께 쓰는 별명 만들기",
                                                tip: "'mood drinker' 같은 재미있는 별명을 붙이면 대화가 더 인상적이고 개인적으로 바뀌어요.",
                                                why: "창의적인 별명은 기억하기 쉬운 순간을 만들어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "c_a1b2",
                                            speaker: .me,
                                            indonesian: "Wah, saya gak bisa matcha, pahit banget 😅",
                                            korean: "와, 저는 말차 못 마셔요, 너무 써요",
                                            romanization: "Wah, sa-ya gak bi-sa mat-cha, pa-hit ba-nget",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "입맛의 한계 인정하기",
                                                tip: "어떤 걸 즐기지 못한다고 솔직히 인정하면 진솔하게 느껴지고 웃음을 불러요.",
                                                why: "입맛에 솔직하면 상대도 편하게 자기 취향을 이야기해요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "c_a2",
                            speaker: .me,
                            indonesian: "Iya! Terus suasananya nyaman banget buat kerja 💻",
                            korean: "맞아요! 그리고 분위기가 일하기 너무 좋아요",
                            romanization: "I-ya! Te-rus sua-sa-na-nya nya-man ba-nget bu-at ker-ja",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "개인적인 이유 더하기",
                                tip: "그곳을 좋아하는 구체적인 이유를 말하면 더 깊은 이야기가 열려요.",
                                why: "구체적인 이유는 더 개인적인 대답을 이끌어 내요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "c_a2a",
                                    speaker: .other,
                                    indonesian: "Bener! WiFi-nya kenceng juga 😄 Kamu WFC di sini?",
                                    korean: "맞아요! 와이파이도 빠르고요. 여기서 재택해요?",
                                    romanization: "Be-ner! Wi-fi-nya ken-ceng ju-ga. Ka-mu WFC di si-ni",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "c_a2a1",
                                            speaker: .me,
                                            indonesian: "Kadang-kadang, lebih produktif di sini 😊",
                                            korean: "가끔요, 여기서 더 생산적이에요",
                                            romanization: "Ka-dang-ka-dang, le-bih pro-duk-tif di si-ni",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "일하는 방식 나누기",
                                                tip: "나만의 일하는 방식을 나누면 생산성과 생활 방식에 대한 흥미로운 주제가 열려요.",
                                                why: "일하는 방식은 요즘 시대에 아주 와닿는 주제예요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "c_a2a2",
                                            speaker: .me,
                                            indonesian: "Gak, takut kecanduan kafe kalau dibiasin 😅",
                                            korean: "아니요, 습관 들면 카페 중독될까봐요",
                                            romanization: "Gak, ta-kut ke-can-du-an ka-fe ka-lau di-bi-a-sin",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "내 약점에 대한 유머",
                                                tip: "'kecanduan kafe'라고 농담하면 재치 있는 자기 인식이 드러나요.",
                                                why: "자기 자신을 아는 유머는 진솔하게 느껴져서 사랑받아요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "c_a2b",
                                    speaker: .other,
                                    indonesian: "Tapi saya susah konsentrasi kalau ramai gini 😅",
                                    korean: "근데 저는 이렇게 시끄러우면 집중이 안 돼요",
                                    romanization: "Ta-pi sa-ya su-sah kon-sen-tra-si ka-lau ra-mai gi-ni",
                                    polarity: .negative,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "c_a2b1",
                                            speaker: .me,
                                            indonesian: "Oh, saya malah fokus kalau ada background noise! 🎧",
                                            korean: "어, 저는 오히려 배경 소음이 있을 때 집중 돼요!",
                                            romanization: "Oh, sa-ya ma-lah fo-kus ka-lau a-da back-ground noi-se",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "흥미로운 차이",
                                                tip: "일하는 방식의 흥미로운 차이를 말하면 성격에 대한 이야기로 이어져요.",
                                                why: "진솔한 차이가 빈말 같은 동의보다 더 흥미로워요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "c_a2b2",
                                            speaker: .me,
                                            indonesian: "Iya, tergantung mood juga sih, kadang ganggu juga 😅",
                                            korean: "맞아요, 기분에 따라 달라요, 가끔 방해될 때도 있어요",
                                            romanization: "I-ya, ter-gan-tung mood ju-ga sih, ka-dang gang-gu ju-ga",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "일부만 동의하기",
                                                tip: "일부만 동의하면 양쪽을 다 이해한다는 게 보여요. 그냥 맞장구치는 것보다 솔직해요.",
                                                why: "결이 있는 동의가 더 의미 있어요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                ),
                ConversationNode(
                    id: "c_b",
                    speaker: .other,
                    indonesian: "Belum pernah ke sini, rekomendasinya apa? 😊",
                    korean: "처음 와봤는데, 뭐가 맛있어요?",
                    romanization: "Be-lum per-nah ke si-ni, re-ko-men-da-si-nya a-pa",
                    polarity: .positive,
                    coachTip: CoachTip(
                        label: "추천 요청 = 절호의 기회",
                        tip: "추천을 부탁받았다는 건 상대가 내 의견을 믿는다는 뜻이에요. 반갑게 추천해 주세요.",
                        why: "추천을 부탁받을 만큼 믿음을 얻는 건 좋은 관계의 시작이에요."
                    ),
                    children: [
                        ConversationNode(
                            id: "c_b1",
                            speaker: .me,
                            indonesian: "Coba cold brew-nya! Favoritnya banyak orang 🥤",
                            korean: "콜드브루 마셔봐요! 많은 사람들이 좋아해요",
                            romanization: "Co-ba cold brew-nya! Fa-vo-rit-nya ba-nyak o-rang",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "사회적 증거로 추천하기",
                                tip: "'favoritnya banyak orang'을 덧붙이면 추천이 더 믿음직하게 느껴져요.",
                                why: "사회적 증거는 추천에 대한 확신을 높여요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "c_b1a",
                                    speaker: .other,
                                    indonesian: "Wah boleh dicoba! Makasih rekomendasinya 😊",
                                    korean: "오 해봐야겠어요! 추천 감사해요",
                                    romanization: "Wah bo-leh di-co-ba! Ma-ka-sih re-ko-men-da-si-nya",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "c_b1a1",
                                            speaker: .me,
                                            indonesian: "Sama-sama! Nanti kasih tahu rasanya gimana ya 😊",
                                            korean: "별말씀을요! 나중에 맛이 어땠는지 알려줘요",
                                            romanization: "Sa-ma-sa-ma! Na-nti ka-sih ta-hu ra-sa-nya gi-ma-na ya",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "다음 대화 약속하기",
                                                tip: "'Nanti kasih tahu'는 다음에 다시 이야기할 자연스러운 이유를 만들어요.",
                                                why: "작은 약속은 이어지는 관계를 위한 투자예요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "c_b1a2",
                                            speaker: .me,
                                            indonesian: "Semoga cocok ya! Selera orang beda-beda sih 😅",
                                            korean: "맞길 바라요! 사람마다 입맛이 다르니까요",
                                            romanization: "Se-mo-ga co-cok ya! Se-le-ra o-rang be-da-be-da sih",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "겸손한 한마디 덧붙이기",
                                                tip: "추천한 뒤 'selera orang beda-beda'를 덧붙이면 보기 좋은 겸손함이 드러나요.",
                                                why: "겸손한 한마디가 있으면 추천이 강요처럼 느껴지지 않아요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "c_b1b",
                                    speaker: .other,
                                    indonesian: "Saya gak terlalu suka kopi yang pahit... ada lain? 😅",
                                    korean: "저는 쓴 커피를 별로 안 좋아하는데... 다른 건요?",
                                    romanization: "Sa-ya gak ter-la-lu su-ka ko-pi yang pa-hit",
                                    polarity: .negative,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "c_b1b1",
                                            speaker: .me,
                                            indonesian: "Oh! Kalau gitu coba caramel latte-nya 🍮 Manis!",
                                            korean: "오! 그럼 카라멜 라떼 마셔봐요. 달달해요!",
                                            romanization: "Oh! Ka-lau gi-tu co-ba ca-ra-mel lat-te-nya. Ma-nis!",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "추천 맞춰 주기",
                                                tip: "상대의 취향에 맞춰 추천을 바꾸면 정말 귀 기울이고 있다는 게 보여요.",
                                                why: "상대에게 맞춘 추천이 훨씬 값져요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "c_b1b2",
                                            speaker: .me,
                                            indonesian: "Hmm, kafe ini memang strong semua kopinya 😅",
                                            korean: "음, 이 카페 커피가 다 진하긴 해요",
                                            romanization: "Hmm, ka-fe i-ni me-mang strong se-mua ko-pi-nya",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "한계에 솔직하기",
                                                tip: "내 추천이 모두에게 맞지 않을 수 있다고 인정하면 솔직함이 드러나요.",
                                                why: "억지스럽지 않은 솔직함이 지나친 열정보다 더 믿음을 줘요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "c_b2",
                            speaker: .me,
                            indonesian: "Saya juga baru coba tempat ini! Hehe 😅",
                            korean: "저도 여기 처음 와봤어요! ㅎㅎ",
                            romanization: "Sa-ya ju-ga ba-ru co-ba tem-pat i-ni! He-he",
                            polarity: .negative,
                            coachTip: CoachTip(
                                label: "모른다고 유머로 인정하기",
                                tip: "'hehe' 하고 웃으며 모른다고 인정하는 게 아는 척하는 것보다 훨씬 즐거워요.",
                                why: "재미있는 솔직함은 순식간에 친밀감을 만들어요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "c_b2a",
                                    speaker: .other,
                                    indonesian: "Haha kita sama-sama newbie! Eksplor bareng yuk 😄",
                                    korean: "ㅎㅎ 우리 둘 다 처음이네요! 같이 탐색해봐요",
                                    romanization: "Ha-ha ki-ta sa-ma-sa-ma new-bie! Eks-plor ba-reng yuk",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "c_b2a1",
                                            speaker: .me,
                                            indonesian: "Yuk! Petualangan kafe dimulai haha 😄",
                                            korean: "좋아요! 카페 모험 시작이다 ㅎㅎ",
                                            romanization: "Yuk! Pe-tua-la-ngan ka-fe di-mu-lai ha-ha",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "순간을 놀이로 만들기",
                                                tip: "평범한 일을 'petualangan'이라고 부르면 평범한 순간이 특별하고 즐거워져요.",
                                                why: "긍정적으로 바라보면 평범한 상황이 좋은 추억으로 바뀌어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "c_b2a2",
                                            speaker: .me,
                                            indonesian: "Hehe oke! Asal jangan pesan yang aneh-aneh dulu 😅",
                                            korean: "ㅎㅎ 좋아요! 처음에는 너무 특이한 건 시키지 말고요",
                                            romanization: "He-he o-ke! A-sal ja-ngan pe-san yang a-neh-a-neh du-lu",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "조심스러움을 담은 유머",
                                                tip: "'jangan yang aneh-aneh' 같은 재미있는 조건을 붙이면 대화가 가볍고 즐겁게 유지돼요.",
                                                why: "웃으며 말한 조건은 규칙이 아니라 농담처럼 느껴져요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "c_b2b",
                                    speaker: .other,
                                    indonesian: "Oh, jauh-jauh ke sini ternyata sama-sama gak tau 😂",
                                    korean: "어, 여기까지 왔는데 둘 다 모르네요 ㅎㅎ",
                                    romanization: "Oh, jauh-jauh ke si-ni ter-nya-ta sa-ma-sa-ma gak tau",
                                    polarity: .negative,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "c_b2b1",
                                            speaker: .me,
                                            indonesian: "Haha setidaknya kopinya enak! Itu yang penting 😄",
                                            korean: "ㅎㅎ 그래도 커피는 맛있으니까요! 그게 중요한 거죠",
                                            romanization: "Ha-ha se-ti-dak-nya ko-pi-nya e-nak! I-tu yang pen-ting",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "좋은 점 찾기",
                                                tip: "이상적이지 않은 상황에서도 좋은 점을 찾으면 유쾌한 낙관이 드러나요.",
                                                why: "좋은 점을 찾으면 어색한 순간이 재미있는 추억으로 바뀌어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "c_b2b2",
                                            speaker: .me,
                                            indonesian: "Haha iya, review online kadang menyesatkan juga 😅",
                                            korean: "ㅎㅎ 맞아요, 온라인 리뷰가 가끔 과장되기도 하죠",
                                            romanization: "Ha-ha i-ya, re-view on-line ka-dang me-nye-sat-kan ju-ga",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "공감 가는 가벼운 비판",
                                                tip: "많은 사람이 느끼는 것에 대한 가벼운 비판('review online menyesatkan')은 함께 겪은 경험으로 연결을 만들어요.",
                                                why: "가볍게 나누는 같은 불만은 관계를 더 가깝게 해요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                )
            ]
        ),
        difficulty: .intermediate
    )
}

// ─────────────────────────────────────────────────
// MARK: Scenario 4: Di Tempat Kerja (직장에서)
// ─────────────────────────────────────────────────
extension ConversationData {
    static let scenarioWork = ConversationScenario(
        title: "Di Tempat Kerja",
        titleKo: "직장에서",
        description: "Obrolan ringan di lingkungan kerja",
        emoji: "💼",
        root: ConversationNode(
            id: "k_root",
            speaker: .me,
            indonesian: "Selamat pagi! Udah ada kerjaan banyak hari ini? 😊",
            korean: "좋은 아침이에요! 오늘 일이 많아요?",
            romanization: "Se-la-mat pa-gi! U-dah a-da ker-ja-an ba-nyak ha-ri i-ni",
            polarity: .neutral,
            coachTip: CoachTip(
                label: "상황에 맞는 시작",
                tip: "직장에서 일에 대해 묻는 것은 아주 적절하고 자연스러운 시작이에요.",
                why: "상황에 맞는 질문은 캐묻는 게 아니라 자연스럽게 느껴져요."
            ),
            children: [
                ConversationNode(
                    id: "k_a",
                    speaker: .other,
                    indonesian: "Lumayan! Ada meeting pagi ini. Kamu? 📋",
                    korean: "꽤 있어요! 오늘 아침 회의 있어요. 당신은요?",
                    romanization: "Lu-ma-yan! A-da mee-ting pa-gi i-ni. Ka-mu",
                    polarity: .positive,
                    coachTip: nil,
                    children: [
                        ConversationNode(
                            id: "k_a1",
                            speaker: .me,
                            indonesian: "Juga ada! Semoga meetingnya produktif ya 🙏",
                            korean: "저도요! 회의가 생산적이길 바라요",
                            romanization: "Ju-ga a-da! Se-mo-ga mee-ting-nya pro-duk-tif ya",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "경험 나누기 + 좋은 바람",
                                tip: "다른 사람의 성공을 빌어 주면 큰 노력 없이도 아주 좋은 인상을 남겨요.",
                                why: "진심 어린 작은 응원은 오래 기억에 남아요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "k_a1a",
                                    speaker: .other,
                                    indonesian: "Makasih! Kamu juga ya. Lagi project apa sekarang? 😊",
                                    korean: "감사해요! 당신도요. 지금 어떤 프로젝트 하고 있어요?",
                                    romanization: "Ma-ka-sih! Ka-mu ju-ga ya. La-gi pro-ject a-pa se-ka-rang",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "k_a1a1",
                                            speaker: .me,
                                            indonesian: "Lagi handle launching produk baru, seru banget! 🚀",
                                            korean: "신제품 런칭 맡고 있는데, 정말 재밌어요!",
                                            romanization: "La-gi han-dle laun-ching pro-duk ba-ru, se-ru ba-nget",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "일의 즐거움 나누기",
                                                tip: "'seru banget'처럼 일을 신나게 이야기하면 전염되는 열정이 드러나요.",
                                                why: "일에 대한 열정은 사람들이 더 듣고 싶게 만들어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "k_a1a2",
                                            speaker: .me,
                                            indonesian: "Lagi banyak deadline, agak overwhelming sih 😅",
                                            korean: "마감이 많아서 좀 벅차긴 해요",
                                            romanization: "La-gi ba-nyak dead-line, a-gak o-ver-whel-ming sih",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "업무량에 솔직하기",
                                                tip: "업무량을 솔직하게 인정하면 진솔함이 드러나요. 사람들은 솔직한 사람과 더 쉽게 가까워져요.",
                                                why: "솔직함은 동료의 공감과 응원을 불러와요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "k_a1b",
                                    speaker: .other,
                                    indonesian: "Semoga meetingnya cepat selesai haha 😄",
                                    korean: "회의가 빨리 끝나길 바라요 ㅎㅎ",
                                    romanization: "Se-mo-ga mee-ting-nya ce-pat se-le-sai ha-ha",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "k_a1b1",
                                            speaker: .me,
                                            indonesian: "Haha iya! Meeting panjang bisa makan energi 😄",
                                            korean: "ㅎㅎ 맞아요! 긴 회의는 에너지를 다 쓰죠",
                                            romanization: "Ha-ha i-ya! Mee-ting pan-jang bi-sa ma-kan e-ner-gi",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "유머로 맞장구치기",
                                                tip: "다른 사람의 바람에 가벼운 유머로 맞장구치면 직장에서 연대감이 생겨요.",
                                                why: "공감 가는 직장 유머는 좋은 팀워크를 만들어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "k_a1b2",
                                            speaker: .me,
                                            indonesian: "Sepertinya meeting ini agak panjang... 😔",
                                            korean: "이 회의는 좀 길 것 같아요...",
                                            romanization: "Se-per-ti-nya mee-ting i-ni a-gak pan-jang",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "가벼운 걱정 나누기",
                                                tip: "회의에 대한 작은 걱정을 나누면 재미있는 동병상련이 생겨요.",
                                                why: "함께 나누는 가벼운 불평은 딱딱한 직장 분위기를 풀어 줘요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "k_a2",
                            speaker: .me,
                            indonesian: "Wah, semangat ya meetingnya! Saya belum ada 😅",
                            korean: "와, 회의 파이팅이에요! 저는 아직 없어요",
                            romanization: "Wah, se-ma-ngat ya mee-ting-nya! Sa-ya be-lum a-da",
                            polarity: .negative,
                            coachTip: CoachTip(
                                label: "응원 + 내 상황 대비",
                                tip: "상대를 응원하면서 내 상황도 나누면 균형 잡힌 대화가 돼요.",
                                why: "솔직한 대비가 대화를 더 자연스럽게 만들어요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "k_a2a",
                                    speaker: .other,
                                    indonesian: "Enak banget! Kamu kerja santai hari ini dong 😄",
                                    korean: "좋겠다! 오늘 여유롭게 일하겠네요",
                                    romanization: "E-nak ba-nget! Ka-mu ker-ja san-tai ha-ri i-ni dong",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "k_a2a1",
                                            speaker: .me,
                                            indonesian: "Haha semoga! Tapi deadline tetap ada 😅",
                                            korean: "ㅎㅎ 그러길 바라요! 그래도 마감은 있어요",
                                            romanization: "Ha-ha se-mo-ga! Ta-pi dead-line te-tap a-da",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "낙관적이지만 현실적으로",
                                                tip: "낙관적으로 답하면서도 현실을 덧붙이면 성숙하고 솔직해 보여요.",
                                                why: "낙관과 현실 감각의 균형은 아주 매력적이에요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "k_a2a2",
                                            speaker: .me,
                                            indonesian: "Iya, tapi rasanya malah susah fokus kalau santai 😅",
                                            korean: "맞아요, 근데 여유로우면 오히려 집중이 안 되더라고요",
                                            romanization: "I-ya, ta-pi ra-sa-nya ma-lah su-sah fo-kus ka-lau san-tai",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "공감 가는 모순",
                                                tip: "'santai tapi susah fokus'처럼 많은 사람이 느끼는 모순을 말하면 금세 통해요.",
                                                why: "공감 가는 모순은 상대에게서 'saya juga!'를 끌어내요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "k_a2b",
                                    speaker: .other,
                                    indonesian: "Aduh, iri deh. Meeting saya dari pagi 😓",
                                    korean: "아, 부럽다. 저는 아침부터 회의예요",
                                    romanization: "A-duh, i-ri deh. Mee-ting sa-ya da-ri pa-gi",
                                    polarity: .negative,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "k_a2b1",
                                            speaker: .me,
                                            indonesian: "Wah, semangat ya! Nanti traktir kopi deh 😊",
                                            korean: "와, 파이팅이에요! 나중에 커피 살게요",
                                            romanization: "Wah, se-ma-ngat ya! Na-nti trak-tir ko-pi deh",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "행동으로 공감하기",
                                                tip: "공감의 표시로 커피를 사겠다고 하는 건 구체적이고 따뜻한 방법이에요.",
                                                why: "실제 행동은 말보다 더 큰 관심을 전해요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "k_a2b2",
                                            speaker: .me,
                                            indonesian: "Waduh kasihan... meeting dari pagi itu berat 😔",
                                            korean: "어머 안됐다... 아침부터 회의는 힘들죠",
                                            romanization: "Wa-duh ka-si-han... mee-ting da-ri pa-gi i-tu be-rat",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "피곤함 인정해 주기",
                                                tip: "무언가가 힘들다고 인정해 주면 상대의 상황에 깊이 공감한다는 게 보여요.",
                                                why: "감정을 인정해 주면 상대는 평가받는 게 아니라 이해받는다고 느껴요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                ),
                ConversationNode(
                    id: "k_b",
                    speaker: .other,
                    indonesian: "Eh, kamu udah makan siang? Mau bareng gak? 🍱",
                    korean: "어, 점심 먹었어요? 같이 먹을래요?",
                    romanization: "Eh, ka-mu u-dah ma-kan si-ang? Mau ba-reng gak",
                    polarity: .positive,
                    coachTip: CoachTip(
                        label: "점심 제안",
                        tip: "점심 제안은 직장에서 관계를 가깝게 하는 가장 자연스러운 방법이에요. 놓치지 마세요!",
                        why: "함께 밥 먹는 것은 회사에서 가장 강력한 사교 의식이에요."
                    ),
                    children: [
                        ConversationNode(
                            id: "k_b1",
                            speaker: .me,
                            indonesian: "Belum! Mau kemana? Saya ikut! 😊",
                            korean: "아직요! 어디 가요? 저 따라갈게요!",
                            romanization: "Be-lum! Mau ke-ma-na? Sa-ya i-kut!",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "반갑게 수락하기",
                                tip: "제안을 반갑게 받아들이면 제안한 사람이 기쁘고 자신감도 생겨요.",
                                why: "진심 어린 반가움은 용기 내어 제안한 사람에게 최고의 선물이에요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "k_b1a",
                                    speaker: .other,
                                    indonesian: "Ada warung nasi padang deket sini, enak! 🍛",
                                    korean: "근처에 나시 빠당 식당 있는데, 맛있어요!",
                                    romanization: "A-da wa-rung na-si pa-dang de-ket si-ni, e-nak",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "k_b1a1",
                                            speaker: .me,
                                            indonesian: "Asik! Nasi padang favorit saya juga 😋",
                                            korean: "좋아요! 저도 나시 빠당 제일 좋아해요",
                                            romanization: "A-sik! Na-si pa-dang fa-vo-rit sa-ya ju-ga",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "같은 취향 찾기",
                                                tip: "좋아하는 음식이 같다는 걸 발견하는 건 강력하고 즐거운 유대의 순간이에요.",
                                                why: "음식 취향이 같으면 아주 개인적인 연결이 생겨요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "k_b1a2",
                                            speaker: .me,
                                            indonesian: "Wah, saya jarang makan pedas... tapi boleh dicoba! 😅",
                                            korean: "와, 저는 매운 거를 잘 못 먹는데... 그래도 한번 가봐요!",
                                            romanization: "Wah, sa-ya ja-rang ma-kan pe-das... ta-pi bo-leh di-co-ba",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "새로운 것 시도하기",
                                                tip: "익숙한 것에서 벗어나 새로운 걸 시도하려는 모습은 유연함과 사교적 용기를 보여 줘요.",
                                                why: "시도해 보려는 태도는 아주 매력적이고 상대의 선택을 존중하는 거예요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "k_b1b",
                                    speaker: .other,
                                    indonesian: "Belum tau juga sih, mau cari-cari dulu? 😄",
                                    korean: "저도 아직 모르겠어요, 같이 찾아볼까요?",
                                    romanization: "Be-lum tau ju-ga sih, mau ca-ri-ca-ri du-lu",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "k_b1b1",
                                            speaker: .me,
                                            indonesian: "Yuk! Petualangan makan siang dimulai 😄🍴",
                                            korean: "좋아요! 점심 모험 시작이다 ㅎㅎ",
                                            romanization: "Yuk! Pe-tua-la-ngan ma-kan si-ang di-mu-lai",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "즐겁게 바라보기",
                                                tip: "먹을 곳을 찾는 걸 'petualangan'이라고 부르면 평범한 일이 기다려지는 일로 바뀌어요.",
                                                why: "긍정적으로 바라보면 평범한 순간이 더 인상적으로 느껴져요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "k_b1b2",
                                            speaker: .me,
                                            indonesian: "Hmm, waktunya singkat, ada yang deket? 😅",
                                            korean: "음, 시간이 짧은데, 근처에 뭐 있어요?",
                                            romanization: "Hmm, wak-tu-nya sing-kat, a-da yang de-ket",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "실용적이지만 따뜻하게",
                                                tip: "시간 제약을 가볍게 짚어 주면 모두의 사정을 생각하고 있다는 게 보여요.",
                                                why: "정중하게 전하는 실용성은 상황을 잘 읽고 있다는 걸 보여 줘요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "k_b2",
                            speaker: .me,
                            indonesian: "Makasih, tapi tadi udah beli makan bawa sendiri 😅",
                            korean: "감사해요, 근데 아까 도시락 사왔어요",
                            romanization: "Ma-ka-sih, ta-pi ta-di u-dah be-li ma-kan ba-wa sen-di-ri",
                            polarity: .negative,
                            coachTip: CoachTip(
                                label: "따뜻하게 이유를 말하며 거절하기",
                                tip: "거절할 때 짧게 이유를 말하면 따뜻하게 느껴지고 상대가 실망하지 않아요.",
                                why: "이유가 있으면 거절이 차갑지 않고 개인적으로 느껴져요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "k_b2a",
                                    speaker: .other,
                                    indonesian: "Oh, rajin banget! Masak sendiri? 😮",
                                    korean: "오, 부지런하네요! 직접 만들었어요?",
                                    romanization: "Oh, ra-jin ba-nget! Ma-sak sen-di-ri",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "k_b2a1",
                                            speaker: .me,
                                            indonesian: "Iya! Lagi diet jadi masak sendiri lebih sehat 😊",
                                            korean: "네! 다이어트 중이라 직접 만드는 게 더 건강해요",
                                            romanization: "I-ya! La-gi di-et ja-di ma-sak sen-di-ri le-bih se-hat",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "건강한 목표 나누기",
                                                tip: "건강한 목표를 긍정적으로 이야기하면 응원과 존중을 받아요.",
                                                why: "함께 나눈 건강한 목표는 종종 다른 사람에게 영감을 줘요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "k_b2a2",
                                            speaker: .me,
                                            indonesian: "Haha enggak, beli di warung deket rumah 😅",
                                            korean: "ㅎㅎ 아니요, 집 근처 식당에서 샀어요",
                                            romanization: "Ha-ha eng-gak, be-li di wa-rung de-ket ru-mah",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "유머로 오해 바로잡기",
                                                tip: "지나치게 높게 본 오해를 웃으며 바로잡으면 진솔한 겸손함이 드러나요.",
                                                why: "실제보다 더 나은 척하지 않는 것이 건강한 자신감의 표시예요."
                                            ),
                                            children: []
                                        )
                                    ]
                                ),
                                ConversationNode(
                                    id: "k_b2b",
                                    speaker: .other,
                                    indonesian: "Oh sayang deh, besok bareng ya kalau bisa! 😊",
                                    korean: "아쉽다, 내일은 같이 가요!",
                                    romanization: "Oh sa-yang deh, be-sok ba-reng ya ka-lau bi-sa",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "k_b2b1",
                                            speaker: .me,
                                            indonesian: "Iya! Besok saya gak bawa bekal, jadi boleh! 😊",
                                            korean: "네! 내일은 도시락 안 싸와요, 같이 가요!",
                                            romanization: "I-ya! Be-sok sa-ya gak ba-wa be-kal, ja-di bo-leh",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "다음 약속 확인하기",
                                                tip: "내일 약속을 구체적으로 확인하면 진심이 드러나고 상대도 기뻐해요.",
                                                why: "구체적인 확인은 'iya kapan-kapan'보다 훨씬 의미 있어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "k_b2b2",
                                            speaker: .me,
                                            indonesian: "Boleh! Tapi tergantung deadline juga sih 😅",
                                            korean: "좋아요! 근데 마감이 없을 때만요 ㅎㅎ",
                                            romanization: "Bo-leh! Ta-pi ter-gan-tung dead-line ju-ga sih",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "조건부로 수락하기",
                                                tip: "현실적인 조건을 달고 제안을 받아들이면 솔직함이 드러나요. 빈 약속보다 나아요.",
                                                why: "지키지 못할 과한 확답보다 현실적인 약속이 더 존중받아요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                )
            ]
        ),
        difficulty: .advanced
    )
}

// ─────────────────────────────────────────────────
// MARK: Scenario 5: Di Restoran (식당에서)
// ─────────────────────────────────────────────────
extension ConversationData {
    static let scenarioRestoran = ConversationScenario(
        title: "Di Restoran",
        titleKo: "식당에서",
        description: "Percakapan lengkap di restoran, dari memesan sampai membayar",
        emoji: "🍜",
        root: ConversationNode(
            id: "rst_root",
            speaker: .me,
            indonesian: "Selamat siang! Meja untuk dua orang, tolong.",
            korean: "안녕하세요! 두 명 자리 부탁해요.",
            romanization: "슬라맛 시앙! 메자 운툭 두아 오랑, 똘롱",
            polarity: .neutral,
            coachTip: CoachTip(
                label: "식당에서 첫마디",
                tip: "인사 뒤에 바로 인원수를 말하세요. 직원이 가장 먼저 묻는 것이 그거예요.",
                why: "필요한 정보를 말하는 게 긴 인사치레보다 효율적이에요."
            ),
            children: [
                // ── A: Langsung diajak duduk
                ConversationNode(
                    id: "rst_a",
                    speaker: .other,
                    indonesian: "Silakan! Ikut saya ya. Ini menunya.",
                    korean: "어서오세요! 이쪽으로 오세요. 메뉴 여기 있습니다.",
                    romanization: "실라깐! 이꿋 사야 야. 이니 메누냐",
                    polarity: .positive,
                    coachTip: CoachTip(
                        label: "이상적인 직원 응대",
                        tip: "직원이 바로 자리로 안내한다면 테이블이 있다는 뜻이에요. 짧게 고맙다고 하면 충분해요.",
                        why: "처음부터 간결하면 대화가 더 매끄럽게 흘러가요."
                    ),
                    children: [
                        // A1: Tanya rekomendasi
                        ConversationNode(
                            id: "rst_a1",
                            speaker: .me,
                            indonesian: "Apa rekomendasinya di sini?",
                            korean: "뭐 추천해주실래요?",
                            romanization: "아빠 레꼬멘다시냐 디 시니?",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "추천 묻기 전략",
                                tip: "추천을 묻는 건 직원과 대화를 여는 가장 자연스러운 방법이자 관심을 보여 주는 방법이에요.",
                                why: "사람들은 추천하는 걸 좋아해요. 그래서 직원이 더 친절해져요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "rst_a1a",
                                    speaker: .other,
                                    indonesian: "Nasi goreng kami paling laris, Pak/Bu. Enak sekali!",
                                    korean: "저희 나시고렝이 제일 잘 나가요. 정말 맛있어요!",
                                    romanization: "나시 고렝 까미 빨링 라리스, 빡/부. 에낙 스깔리!",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "rst_a1a1",
                                            speaker: .me,
                                            indonesian: "Baik, satu nasi goreng. Apakah pedas?",
                                            korean: "그럼 나시고렝 하나요. 매워요?",
                                            romanization: "바익, 사뚜 나시 고렝. 아빠까 쁘다스?",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "주문 + 확인 한 번에",
                                                tip: "바로 주문하면서 맛을 물어보는 게 효율적이에요. 직원은 원하는 걸 아는 손님을 반가워해요.",
                                                why: "방향이 분명한 대화는 서로의 시간을 아껴 줘요."
                                            ),
                                            children: [
                                                ConversationNode(
                                                    id: "rst_a1a1a",
                                                    speaker: .other,
                                                    indonesian: "Sedikit pedas. Mau dikurangi?",
                                                    korean: "조금 매워요. 줄여드릴까요?",
                                                    romanization: "스디낏 쁘다스. 마우 디꾸랑이?",
                                                    polarity: .positive,
                                                    coachTip: nil,
                                                    children: [
                                                        ConversationNode(
                                                            id: "rst_a1a1a1",
                                                            speaker: .me,
                                                            indonesian: "Tolong tidak pedas, ya. Terima kasih!",
                                                            korean: "안 맵게 해주세요. 감사합니다!",
                                                            romanization: "똘롱 띠닥 쁘다스, 야. 뜨리마 까시!",
                                                            polarity: .positive,
                                                            coachTip: CoachTip(
                                                                label: "Tolong + ya = 공손한 부탁",
                                                                tip: "'Tolong ~ ya'는 식당에서 무언가를 부탁할 때 가장 공손한 조합이에요.",
                                                                why: "끝에 붙는 'ya'가 부탁을 부드럽게 해서 명령처럼 들리지 않아요."
                                                            ),
                                                            children: []
                                                        ),
                                                        ConversationNode(
                                                            id: "rst_a1a1a2",
                                                            speaker: .me,
                                                            indonesian: "Tidak apa-apa, pedas saja.",
                                                            korean: "괜찮아요, 그냥 매운 걸로요.",
                                                            romanization: "띠닥 아빠아빠, 쁘다스 사자",
                                                            polarity: .negative,
                                                            coachTip: CoachTip(
                                                                label: "있는 그대로 받아들이기",
                                                                tip: "'Tidak apa-apa'는 불평 없이 상황을 받아들일 때 자주 쓰는 무난한 대답이에요.",
                                                                why: "작은 일에 유연하면 기분 좋은 인상을 남겨요."
                                                            ),
                                                            children: []
                                                        )
                                                    ]
                                                )
                                            ]
                                        ),
                                        ConversationNode(
                                            id: "rst_a1a2",
                                            speaker: .me,
                                            indonesian: "Ada menu vegetarian? Saya tidak makan daging.",
                                            korean: "채식 메뉴 있어요? 저 고기 안 먹어요.",
                                            romanization: "아다 메누 베게따리안? 사야 띠닥 마깐 다깅",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "중요한 정보 먼저",
                                                tip: "못 먹는 음식은 주문 전에 말해 두세요. 그래야 나중에 주문을 바꾸느라 번거롭지 않아요.",
                                                why: "처음에 문제를 막는 게 음식이 나온 뒤 항의하는 것보다 훨씬 효율적이에요."
                                            ),
                                            children: [
                                                ConversationNode(
                                                    id: "rst_a1a2a",
                                                    speaker: .other,
                                                    indonesian: "Ada gado-gado dan tahu tempe, Bu/Pak.",
                                                    korean: "가도가도랑 두부 템페 있어요.",
                                                    romanization: "아다 가도가도 단 따후 뗌뻬, 부/빡",
                                                    polarity: .positive,
                                                    coachTip: nil,
                                                    children: [
                                                        ConversationNode(
                                                            id: "rst_a1a2a1",
                                                            speaker: .me,
                                                            indonesian: "Gado-gado satu, terima kasih! Enak sekali sepertinya.",
                                                            korean: "가도가도 하나요, 감사합니다! 맛있겠어요.",
                                                            romanization: "가도가도 사뚜, 뜨리마 까시! 에낙 스깔리 스뻐르띠냐",
                                                            polarity: .positive,
                                                            coachTip: CoachTip(
                                                                label: "긍정적인 기대",
                                                                tip: "주문할 때 기대감을 표현하면 직원이 기뻐하고 대화가 따뜻해져요.",
                                                                why: "처음의 칭찬은 식사에 대한 긍정적인 기대를 만들어요."
                                                            ),
                                                            children: []
                                                        ),
                                                        ConversationNode(
                                                            id: "rst_a1a2a2",
                                                            speaker: .me,
                                                            indonesian: "Hmm, saya pikir dulu sebentar, ya.",
                                                            korean: "음, 잠깐 생각해볼게요.",
                                                            romanization: "흠, 사야 삐끼르 둘루 스븐따르, 야",
                                                            polarity: .negative,
                                                            coachTip: CoachTip(
                                                                label: "정중하게 시간 달라고 하기",
                                                                tip: "'sebentar'라고 말하면 아직 망설이는 중이어도 직원의 시간을 존중한다는 게 보여요.",
                                                                why: "정중하게 망설이는 게 급하게 정하고 후회하는 것보다 나아요."
                                                            ),
                                                            children: []
                                                        )
                                                    ]
                                                )
                                            ]
                                        )
                                    ]
                                )
                            ]
                        ),
                        // A2: Langsung pesan
                        ConversationNode(
                            id: "rst_a2",
                            speaker: .me,
                            indonesian: "Saya mau nasi goreng dan es teh manis, ya.",
                            korean: "나시고렝이랑 아이스 밀크티 주세요.",
                            romanization: "사야 마우 나시 고렝 단 에스 떼 마니스, 야",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "바로, 분명하게 주문하기",
                                tip: "'Saya mau + makanan + ya'는 식당에서 주문하는 가장 효율적인 패턴이에요.",
                                why: "분명하게 주문하면 주문이 잘못될 가능성이 줄어요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "rst_a2a",
                                    speaker: .other,
                                    indonesian: "Baik. Ada lagi?",
                                    korean: "알겠습니다. 더 필요한 거 있으세요?",
                                    romanization: "바익. 아다 라기?",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "rst_a2a1",
                                            speaker: .me,
                                            indonesian: "Sudah, terima kasih!",
                                            korean: "다 됐어요, 감사합니다!",
                                            romanization: "수다, 뜨리마 까시!",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "Sudah — 주문을 마치는 마법의 말",
                                                tip: "'Sudah'는 끝났다, 충분하다는 뜻이에요. 식당에서 주문을 마칠 때 가장 두루 쓰이는 말이에요.",
                                                why: "짧고 공손한 한마디로 직원이 계속 기다리지 않게 할 수 있어요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "rst_a2a2",
                                            speaker: .me,
                                            indonesian: "Tambah air putih, tolong.",
                                            korean: "생수도 주세요.",
                                            romanization: "땀바 아이르 뿌띠, 똘롱",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "Tambah = 더 달라고 하기",
                                                tip: "'Tambah + benda'는 더 달라고 할 때 가장 짧은 방법이에요. 긴 문장은 필요 없어요.",
                                                why: "간결하게 말하면 직원이 응대하기 쉬워요."
                                            ),
                                            children: [
                                                ConversationNode(
                                                    id: "rst_a2a2a",
                                                    speaker: .other,
                                                    indonesian: "Tentu. Sebentar ya.",
                                                    korean: "물론이죠. 잠깐만요.",
                                                    romanization: "뜬뚜. 스븐따르 야",
                                                    polarity: .positive,
                                                    coachTip: nil,
                                                    children: []
                                                )
                                            ]
                                        )
                                    ]
                                )
                            ]
                        )
                    ]
                ),
                // ── B: Sedang penuh
                ConversationNode(
                    id: "rst_b",
                    speaker: .other,
                    indonesian: "Maaf, sedang penuh. Mau menunggu?",
                    korean: "죄송해요, 지금 만석이에요. 기다리실래요?",
                    romanization: "마아프, 스당 쁘누. 마우 므눙구?",
                    polarity: .negative,
                    coachTip: CoachTip(
                        label: "반갑지 않은 소식 받아들이기",
                        tip: "자리가 다 찼다는 말을 들었을 때 긍정적인 반응(기다리기)과 부정적인 반응(떠나기)은 남기는 인상이 달라요.",
                        why: "이상적이지 않은 상황에 대한 반응이 그 사람의 성격을 보여 줘요."
                    ),
                    children: [
                        ConversationNode(
                            id: "rst_b1",
                            speaker: .me,
                            indonesian: "Iya, kami tunggu. Sekitar berapa menit?",
                            korean: "네, 기다릴게요. 얼마나 걸려요?",
                            romanization: "이야, 까미 뚱구. 스끼따르 브라빠 므닛?",
                            polarity: .positive,
                            coachTip: CoachTip(
                                label: "확인 + 자세히 묻기",
                                tip: "기다리기로 했다면 바로 예상 시간을 물어보세요. 내 시간을 현명하게 아낀다는 게 보여요.",
                                why: "시간 정보가 있으면 계속 기다릴지 말지 정할 수 있어요."
                            ),
                            children: [
                                ConversationNode(
                                    id: "rst_b1a",
                                    speaker: .other,
                                    indonesian: "Sekitar 10 menit, ya. Silakan menunggu di sana.",
                                    korean: "10분 정도요. 저기서 기다려주세요.",
                                    romanization: "스끼따르 스뿔루 므닛, 야. 실라깐 므눙구 디 사나",
                                    polarity: .positive,
                                    coachTip: nil,
                                    children: [
                                        ConversationNode(
                                            id: "rst_b1a1",
                                            speaker: .me,
                                            indonesian: "Tidak apa-apa. Terima kasih, ya!",
                                            korean: "괜찮아요. 감사합니다!",
                                            romanization: "띠닥 아빠아빠. 뜨리마 까시, 야!",
                                            polarity: .positive,
                                            coachTip: CoachTip(
                                                label: "Tidak Apa-apa = 유연함",
                                                tip: "자세한 설명을 듣고 'Tidak apa-apa'라고 하면 상황을 너그럽게 받아들인다는 게 보여요.",
                                                why: "차분하게 정보를 받아들이면 기분 좋은 손님이라는 인상을 남겨요."
                                            ),
                                            children: []
                                        ),
                                        ConversationNode(
                                            id: "rst_b1a2",
                                            speaker: .me,
                                            indonesian: "Lama juga ya... oke, kami tunggu.",
                                            korean: "좀 오래 걸리네요… 알겠어요, 기다릴게요.",
                                            romanization: "라마 주가 야... 오케, 까미 뚱구",
                                            polarity: .negative,
                                            coachTip: CoachTip(
                                                label: "솔직하지만 공손하게",
                                                tip: "(오래 걸린다는) 느낌을 말하면서도 기다리기로 하면 상처 주지 않는 솔직함이 드러나요.",
                                                why: "감정을 표현한 뒤 긍정적으로 결정하면 진솔하게 느껴져요."
                                            ),
                                            children: []
                                        )
                                    ]
                                )
                            ]
                        ),
                        ConversationNode(
                            id: "rst_b2",
                            speaker: .me,
                            indonesian: "Tidak apa-apa, terima kasih. Kami pergi dulu.",
                            korean: "괜찮아요, 감사합니다. 다음에 올게요.",
                            romanization: "띠닥 아빠아빠, 뜨리마 까시. 까미 쁘르기 둘루",
                            polarity: .negative,
                            coachTip: CoachTip(
                                label: "우아하게 떠나기",
                                tip: "기다리지 않기로 할 때 'tidak apa-apa'라고 말하고 고맙다고 하면 예의 바른 모습이 보여요.",
                                why: "그곳에서 식사하지 않더라도 좋은 인상을 남기는 건 사람 관계를 위한 투자예요."
                            ),
                            children: []
                        )
                    ]
                )
            ]
        ),
        difficulty: .beginner
    )
}
