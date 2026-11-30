import Foundation

// MARK: - Builder Helpers

private func t(_ label: String, _ tip: String, _ why: String) -> CoachTip {
    CoachTip(label: label, tip: tip, why: why)
}

private func me(
    _ id: String, _ idn: String, _ ko: String, _ rom: String,
    _ pol: Polarity = .neutral, _ coach: CoachTip? = nil,
    _ kids: [ConversationNode] = []
) -> ConversationNode {
    ConversationNode(id: id, speaker: .me, indonesian: idn, korean: ko,
                     romanization: rom, polarity: pol, coachTip: coach, children: kids)
}

private func other(
    _ id: String, _ idn: String, _ ko: String, _ rom: String,
    _ pol: Polarity = .neutral, _ coach: CoachTip? = nil,
    _ kids: [ConversationNode] = []
) -> ConversationNode {
    ConversationNode(id: id, speaker: .other, indonesian: idn, korean: ko,
                     romanization: rom, polarity: pol, coachTip: coach, children: kids)
}

/// 시나리오 UUID를 고정한다. (사용자가 추가한 답변이 앱을 껐다 켜도 붙어 있도록)
private func stopUUID(_ seed: Int) -> UUID {
    UUID(uuidString: String(format: "5C0A0000-0000-4000-8000-%012d", seed)) ?? UUID()
}

/// 타임테이블 한 칸. 장소/상황이 곧 시나리오의 제목과 설명이 된다.
private func stop(
    id: String, seed: Int, time: String, emoji: String,
    place: String, placeKo: String, situation: String,
    transit: String? = nil,
    difficulty: ConversationScenario.Difficulty = .beginner,
    root: ConversationNode
) -> JourneyStop {
    JourneyStop(
        id: id, time: time, emoji: emoji, place: place, placeKo: placeKo,
        situation: situation, transitNote: transit,
        scenario: ConversationScenario(
            id: stopUUID(seed),
            title: place, titleKo: placeKo, description: situation,
            emoji: emoji, root: root, difficulty: difficulty
        )
    )
}

// MARK: - All Courses

struct JourneyData {
    static let allCourses: [JourneyCourse] = [tripDay, firstWorkDay, weekendDay]

    /// 주간 시간표에 들어가는 코스 (요일이 정해진 것)
    static var weeklyCourses: [JourneyCourse] { allCourses.filter { !$0.isAnyDay } }
    /// 요일이 없는 코스 (여행처럼 아무 날이나 벌어지는 것)
    static var anyDayCourses: [JourneyCourse] { allCourses.filter { $0.isAnyDay } }

    /// 월요일부터 시작하는 요일 순서 (Calendar.weekday 값)
    static let weekdayOrder: [Int] = [2, 3, 4, 5, 6, 7, 1]

    static func weekdayLabel(_ weekday: Int) -> String {
        // 화면 언어의 짧은 요일 이름 (일·월… / Sun·Mon…)
        let f = DateFormatter()
        f.locale = AppLanguage.isRightToLeft ? .app : Locale(identifier: AppLanguage.native.rawValue)
        return f.shortStandaloneWeekdaySymbols[weekday - 1]
    }

    /// 특정 요일 + 시간대에 벌어지는 장면들
    static func stops(weekday: Int, slot: TimeSlot) -> [(course: JourneyCourse, stop: JourneyStop)] {
        weeklyCourses
            .filter { $0.weekdays.contains(weekday) }
            .flatMap { course in course.stops(in: slot).map { (course, $0) } }
    }
}

// ─────────────────────────────────────────────────
// MARK: Course 1 — Sehari Jalan-Jalan ke Bandung (반둥 여행 첫날)
// ─────────────────────────────────────────────────
extension JourneyData {
    static let tripDay = JourneyCourse(
        id: "trip-bandung",
        title: "Sehari Jalan-Jalan ke Bandung",
        titleKo: "반둥 여행 첫날",
        description: "공항 입국심사부터 밤 호텔 로비까지, 여행자가 하루 동안 반드시 거치는 6개 장면",
        emoji: "🧳",
        difficulty: .beginner,
        weekdays: [],
        dayLabelKo: "여행 가는 날 · 아무 요일이나",
        stops: [
            // ── 09:00 공항
            stop(
                id: "trip-01", seed: 101, time: "09:00", emoji: "✈️",
                place: "Imigrasi Bandara", placeKo: "공항 입국심사",
                situation: "심사관이 방문 목적을 묻습니다. 첫 마디부터 격식체예요.",
                transit: "🚕 공항택시로 감비르역까지 약 60분",
                root: other(
                    "t1_root",
                    "Selamat pagi. Apa tujuan Anda datang ke Indonesia?",
                    "안녕하세요. 인도네시아에 오신 목적이 무엇인가요?",
                    "슬라맛 빠기. 아빠 뚜주안 안다 다땅 끄 인도네시아?",
                    .neutral,
                    t("격식 있는 인사",
                      "직원은 'Anda'를 써요. 한 단어가 아니라 완전한 문장으로 대답하세요.",
                      "입국 심사대에서는 완전한 문장이 존중을 보여 주고 절차도 빨라져요."),
                    [
                        me(
                            "t1_a",
                            "Selamat pagi. Saya berlibur satu minggu di Bandung.",
                            "안녕하세요. 반둥에서 일주일 동안 휴가를 보낼 거예요.",
                            "슬라맛 빠기. 사야 브를리부르 사뚜 밍구 디 반둥.",
                            .positive,
                            t("한 번에 빠짐없이 대답하기",
                              "방문 목적, 머무는 기간, 도시를 한 문장으로 한 번에 말하세요.",
                              "직원이 다시 물을 필요가 없으니 줄이 더 빨리 끝나요."),
                            [
                                other("t1_a1",
                                      "Baik. Selamat berlibur, silakan lewat.",
                                      "좋습니다. 즐거운 여행 되세요, 지나가세요.",
                                      "바익. 슬라맛 브를리부르, 실라깐 레왓.",
                                      .positive),
                                other("t1_a2",
                                      "Baik. Tolong siapkan tiket pulang Anda ya.",
                                      "네. 돌아가는 항공권을 준비해 주세요.",
                                      "바익. 똘롱 시아쁘깐 띠껫 뿔랑 안다 야.",
                                      .neutral)
                            ]
                        ),
                        me(
                            "t1_b",
                            "Jalan-jalan aja.",
                            "그냥 놀러요.",
                            "잘란잘란 아자.",
                            .negative,
                            t("너무 짧은 대답",
                              "'Aja'는 편한 말투예요. 입국 심사대에서 이렇게 짧게 대답하면 덜 공손하게 들려요.",
                              "격식 있는 자리에서 편한 말투를 쓰면 오히려 추가 질문을 받게 돼요."),
                            [
                                other("t1_b1",
                                      "Berapa lama tinggal? Menginap di mana?",
                                      "얼마나 머무시죠? 어디에 묵으시나요?",
                                      "브라빠 라마 띵갈? 믕이납 디 마나?",
                                      .negative),
                                other("t1_b2",
                                      "Oh, berlibur ya. Berapa hari, Pak?",
                                      "아, 휴가시군요. 며칠이신가요?",
                                      "오, 브를리부르 야. 브라빠 하리, 빡?",
                                      .neutral)
                            ]
                        )
                    ]
                )
            ),

            // ── 11:00 기차역
            stop(
                id: "trip-02", seed: 102, time: "11:00", emoji: "🚉",
                place: "Loket Stasiun Gambir", placeKo: "감비르역 매표소",
                situation: "반둥행 기차표를 삽니다. 뒤에 줄이 길어요.",
                transit: "🚆 반둥까지 기차로 약 3시간",
                root: me(
                    "t2_root",
                    "Permisi, masih ada tiket ke Bandung siang ini?",
                    "실례합니다, 오늘 낮 반둥행 표 남아 있나요?",
                    "쁘르미시, 마시 아다 띠껫 끄 반둥 시앙 이니?",
                    .neutral,
                    t("'Permisi'로 시작하기",
                      "'Permisi'는 매표소, 가게, 길거리 어디서든 말을 여는 열쇠예요. 그다음 바로 본론으로 들어가세요.",
                      "앞에 붙인 공손한 한마디가 직원을 더 친절하게 만들어요."),
                    [
                        other(
                            "t2_a",
                            "Ada, Kak. Jam satu dan jam tiga. Mau yang mana?",
                            "있어요. 1시랑 3시요. 어느 걸로 하시겠어요?",
                            "아다, 깍. 잠 사뚜 단 잠 띠가. 마우 양 마나?",
                            .positive, nil,
                            [
                                me("t2_a1",
                                   "Yang jam satu ya. Satu tiket, kelas ekonomi.",
                                   "1시 걸로 할게요. 한 장, 이코노미석이요.",
                                   "양 잠 사뚜 야. 사뚜 띠껫, 끌라스 에꼬노미.",
                                   .positive,
                                   t("빠르고 빠짐없이 정하기",
                                     "시간, 매수, 좌석 등급을 한 번에 말하세요.",
                                     "매표소 줄은 길어요. 빠짐없는 대답은 직원도, 뒤에 선 사람도 고마워해요.")),
                                me("t2_a2",
                                   "Hmm... sebentar, saya pikir dulu ya.",
                                   "음… 잠깐만요, 좀 생각해 볼게요.",
                                   "흠… 스븐따르, 사야 삐끼르 둘루 야.",
                                   .negative,
                                   t("줄 맨 앞에서 미루기",
                                     "생각할 시간이 필요하면 먼저 물러나세요. 'Saya lihat-lihat dulu ya, nanti balik.'",
                                     "줄을 붙잡고 있으면 분위기가 불편해지고 직원도 서두르게 돼요."))
                            ]
                        ),
                        other(
                            "t2_b",
                            "Yang siang habis, Kak. Adanya jam lima sore.",
                            "낮 표는 매진이에요. 오후 5시 것만 있어요.",
                            "양 시앙 하비스, 깍. 아다냐 잠 리마 소레.",
                            .negative, nil,
                            [
                                me("t2_b1",
                                   "Oh, kalau begitu jam lima saja. Perjalanannya berapa jam ya?",
                                   "아, 그럼 5시 걸로 할게요. 몇 시간 걸리나요?",
                                   "오, 깔라우 브기뚜 잠 리마 사자. 쁘르잘라난냐 브라빠 잠 야?",
                                   .positive,
                                   t("받아들이고 이어서 묻기",
                                     "남은 선택지를 받아들인 뒤 작은 질문 하나를 더하면 대화가 따뜻하게 이어져요.",
                                     "이어지는 질문이 나쁜 소식을 평범한 대화로 바꿔 줘요.")),
                                me("t2_b2",
                                   "Yah, kok bisa habis? Saya buru-buru nih.",
                                   "아니, 왜 벌써 매진이에요? 저 급한데요.",
                                   "야, 꼭 비사 하비스? 사야 부루부루 니.",
                                   .negative,
                                   t("직원 탓하지 않기",
                                     "실망하는 건 당연하지만, 창구 너머의 사람에게 돌리지는 마세요.",
                                     "좌석 수는 직원이 정하는 게 아니에요. 탓하면 도움받을 길만 막혀요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 14:30 호텔 체크인
            stop(
                id: "trip-03", seed: 103, time: "14:30", emoji: "🏨",
                place: "Resepsionis Hotel", placeKo: "호텔 체크인",
                situation: "짐을 끌고 프런트에 도착했습니다. 체크인 시간이 애매해요.",
                transit: "🚶 도보 15분, 시내 광장까지",
                root: me(
                    "t3_root",
                    "Selamat siang, saya mau check-in atas nama Kim.",
                    "안녕하세요, 김으로 예약한 체크인하려고요.",
                    "슬라맛 시앙, 사야 마우 첵인 아따스 나마 낌.",
                    .neutral,
                    t("처음에 이름 말하기",
                      "인사 + 용건 + 예약자 이름. 이 세 가지면 체크인을 시작하기에 충분해요.",
                      "프런트 직원이 되묻지 않고 바로 정보를 찾을 수 있어요."),
                    [
                        other(
                            "t3_a",
                            "Selamat siang, Pak Kim. Kamarnya sudah siap. Boleh pinjam paspornya?",
                            "안녕하세요, 김 선생님. 방은 준비됐어요. 여권 좀 주시겠어요?",
                            "슬라맛 시앙, 빡 낌. 까마르냐 수다 시압. 볼레 삔잠 빠스뽀르냐?",
                            .positive, nil,
                            [
                                me("t3_a1",
                                   "Ini paspornya. Kalau bisa, kamarnya yang menghadap gunung ya.",
                                   "여기 여권이요. 가능하면 산이 보이는 방으로 부탁드려요.",
                                   "이니 빠스뽀르냐. 깔라우 비사, 까마르냐 양 믕하답 구눙 야.",
                                   .positive,
                                   t("친절한 작은 부탁",
                                     "'kalau bisa'로 시작하세요. 그러면 부탁이 요구가 아니라 바람처럼 들려요.",
                                     "직원은 거절할 여지를 주는 부탁을 더 자주 들어줘요.")),
                                me("t3_a2",
                                   "Ini. Oh iya, sarapannya mulai jam berapa ya?",
                                   "여기요. 아 참, 조식은 몇 시부터예요?",
                                   "이니. 오 이야, 사라빤냐 물라이 잠 브라빠 야?",
                                   .neutral,
                                   t("시설 묻기",
                                     "아침 식사나 WiFi에 대한 질문은 호텔에서 가장 안전한 스몰토크예요.",
                                     "실용적인 정보도 얻고 이야기를 나눌 계기도 생겨요."))
                            ]
                        ),
                        other(
                            "t3_b",
                            "Mohon maaf, kamarnya baru siap jam empat, Pak.",
                            "죄송하지만 방은 4시에나 준비됩니다.",
                            "모혼 마아프, 까마르냐 바루 시압 잠 음빳, 빡.",
                            .negative, nil,
                            [
                                me("t3_b1",
                                   "Tidak apa-apa. Boleh titip koper dulu di sini?",
                                   "괜찮아요. 그럼 캐리어만 잠깐 맡겨도 될까요?",
                                   "띠닥 아빠아빠. 볼레 띠띱 꼬뻐르 둘루 디 시니?",
                                   .positive,
                                   t("문제를 부탁으로 바꾸기",
                                     "불평하기보다 직원이 지금 바로 해 줄 수 있는 작은 일 하나를 부탁하세요.",
                                     "직원은 도울 수 있어서 안심하고, 내 시간도 낭비되지 않아요.")),
                                me("t3_b2",
                                   "Kok lama sekali? Saya sudah pesan dari bulan lalu.",
                                   "왜 이렇게 오래 걸려요? 지난달에 예약했는데요.",
                                   "꼭 라마 스깔리? 사야 수다 쁘산 다리 불란 랄루.",
                                   .negative,
                                   t("해결책 없는 불평",
                                     "지난 일을 말해도 지금 상황은 바뀌지 않아요.",
                                     "대화가 막히고 직원은 방어적으로 변해요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 16:00 관광지
            stop(
                id: "trip-04", seed: 104, time: "16:00", emoji: "📸",
                place: "Alun-Alun Kota", placeKo: "시내 광장 관광",
                situation: "사진을 찍어줄 사람이 필요합니다. 모르는 사람에게 부탁해요.",
                transit: "🛵 그랩으로 식당까지 20분",
                root: me(
                    "t4_root",
                    "Permisi, boleh minta tolong fotokan kami?",
                    "실례합니다, 사진 한 장만 찍어 주실 수 있을까요?",
                    "쁘르미시, 볼레 민따 똘롱 포또깐 까미?",
                    .neutral,
                    t("'Boleh'로 도움 청하기",
                      "'Boleh minta tolong…?'은 모르는 사람에게 도움을 청하는 가장 부드러운 방법이에요.",
                      "질문 형태라 거절할 여지가 있어서 부담스럽게 느껴지지 않아요."),
                    [
                        other(
                            "t4_a",
                            "Boleh dong! Mau berdiri di depan tugu itu?",
                            "그럼요! 저 탑 앞에 서실래요?",
                            "볼레 동! 마우 브르디리 디 드빤 뚜구 이뚜?",
                            .positive, nil,
                            [
                                me("t4_a1",
                                   "Iya, yang gedungnya kelihatan ya. Makasih banyak, fotonya bagus!",
                                   "네, 건물이 나오게요. 정말 감사해요, 사진 잘 나왔네요!",
                                   "이야, 양 그둥냐 끌리하딴 야. 마까시 바냑, 포또냐 바구스!",
                                   .positive,
                                   t("구체적인 감사",
                                     "'makasih'만 하지 말고 무엇이 좋았는지 말하세요.",
                                     "구체적인 칭찬은 진심으로 느껴지고 도와준 사람을 뿌듯하게 해요.")),
                                me("t4_a2",
                                   "Boleh sekalian yang model potret? Nanti saya fotokan balik.",
                                   "세로로도 한 장 부탁드려도 될까요? 저도 찍어 드릴게요.",
                                   "볼레 스깔리안 양 모델 뽀뜨렛? 난띠 사야 포또깐 발릭.",
                                   .positive,
                                   t("호의에 보답하기",
                                     "나도 도와주겠다고 하면 스쳐 가는 만남이 대화로 바뀌어요.",
                                     "작은 주고받음은 빚진 느낌이 아니라 대등한 느낌을 만들어요."))
                            ]
                        ),
                        other(
                            "t4_b",
                            "Wah, saya buru-buru... tapi boleh deh, satu kali ya.",
                            "아, 제가 좀 급한데… 그래도 한 번은 괜찮아요.",
                            "와, 사야 부루부루… 따삐 볼레 데, 사뚜 깔리 야.",
                            .neutral, nil,
                            [
                                me("t4_b1",
                                   "Satu kali saja cukup, makasih ya! Maaf sudah mengganggu.",
                                   "한 번이면 충분해요, 감사합니다! 방해해서 죄송해요.",
                                   "사뚜 깔리 사자 쭈꿉, 마까시 야! 마아프 수다 믕강구.",
                                   .positive,
                                   t("다른 사람의 시간 존중하기",
                                     "상대가 바쁘다고 하면 부탁을 고집하지 말고 줄이세요.",
                                     "시간을 존중하면 도움이 억지가 아니라 가볍게 느껴져요.")),
                                me("t4_b2",
                                   "Coba beberapa kali ya, biar dapat yang bagus.",
                                   "여러 장 찍어 주세요, 잘 나온 걸로 건지게요.",
                                   "쪼바 브브라빠 깔리 야, 비아르 다빳 양 바구스.",
                                   .negative,
                                   t("점점 커지는 부탁",
                                     "바쁘다는 사람에게 부탁을 더하면 강요하는 느낌이 들어요.",
                                     "작은 친절이 부담으로 바뀌고, 상대는 도와준 걸 후회하게 돼요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 19:00 식당
            stop(
                id: "trip-05", seed: 105, time: "19:00", emoji: "🍜",
                place: "Rumah Makan Sunda", placeKo: "순다 식당 저녁",
                situation: "메뉴판을 못 읽겠습니다. 종업원이 먼저 말을 겁니다.",
                transit: "🚕 호텔까지 10분",
                root: other(
                    "t5_root",
                    "Selamat malam, mau pesan apa, Kak?",
                    "안녕하세요, 무엇을 주문하시겠어요?",
                    "슬라맛 말람, 마우 쁘산 아빠, 깍?",
                    .neutral,
                    t("직원이 먼저 말을 걸어요",
                      "식당에서는 거의 항상 직원이 먼저 인사해요. 한 문장을 준비해 두세요.",
                      "대답을 준비해 두면 질문을 받아도 당황하지 않아요."),
                    [
                        me(
                            "t5_a",
                            "Saya belum tahu menunya. Yang paling enak di sini apa ya?",
                            "메뉴를 잘 몰라서요. 여기서 뭐가 제일 맛있어요?",
                            "사야 블룸 따우 므누냐. 양 빨링 에낙 디 시니 아빠 야?",
                            .positive,
                            t("추천 묻기",
                              "추천을 부탁하는 게 식당에서 대화를 여는 가장 좋은 방법이에요.",
                              "사람들은 자기 의견을 묻는 걸 좋아하고, 나는 가장 좋은 메뉴를 알게 돼요."),
                            [
                                other("t5_a1",
                                      "Kalau di sini, ayam bakar sama karedok paling laris, Kak.",
                                      "여기선 아얌 바까르랑 까레독이 제일 잘 나가요.",
                                      "깔라우 디 시니, 아얌 바까르 사마 까레독 빨링 라리스, 깍.",
                                      .positive),
                                other("t5_a2",
                                      "Coba nasi timbel komplit. Pedasnya bisa disesuaikan kok.",
                                      "나시 띰블 꼼쁠릿 드셔 보세요. 맵기도 조절돼요.",
                                      "쪼바 나시 띰블 꼼쁠릿. 쁘다스냐 비사 디스수아이깐 꼭.",
                                      .positive)
                            ]
                        ),
                        me(
                            "t5_b",
                            "Nasi goreng satu, tidak pedas ya.",
                            "나시고렝 하나요, 안 맵게 해 주세요.",
                            "나시 고렝 사뚜, 띠닥 쁘다스 야.",
                            .neutral,
                            t("무난한 주문",
                              "망설여지면 아는 메뉴를 시키고 맵기 정도를 말하세요.",
                              "'Tidak pedas'는 저녁 식사를 망칠 수 있는 뜻밖의 상황을 막아 줘요."),
                            [
                                other("t5_b1",
                                      "Baik, nasi goreng satu, tidak pedas. Minumnya apa?",
                                      "네, 나시고렝 하나, 안 맵게요. 음료는요?",
                                      "바익, 나시 고렝 사뚜, 띠닥 쁘다스. 미눔냐 아빠?",
                                      .neutral),
                                other("t5_b2",
                                      "Maaf, nasi gorengnya lagi habis, Kak.",
                                      "죄송해요, 나시고렝은 지금 다 떨어졌어요.",
                                      "마아프, 나시 고렝냐 라기 하비스, 깍.",
                                      .negative)
                            ]
                        )
                    ]
                )
            ),

            // ── 21:30 호텔 로비
            stop(
                id: "trip-06", seed: 106, time: "21:30", emoji: "🛎️",
                place: "Lobi Hotel", placeKo: "호텔 로비",
                situation: "내일 일정을 짜야 합니다. 직원에게 현지 정보를 물어봐요.",
                transit: nil,
                difficulty: .intermediate,
                root: me(
                    "t6_root",
                    "Selamat malam. Besok saya mau ke kawah, enaknya berangkat jam berapa ya?",
                    "안녕하세요. 내일 분화구에 가려는데 몇 시에 출발하는 게 좋을까요?",
                    "슬라맛 말람. 베속 사야 마우 끄 까와, 에낙냐 브랑깟 잠 브라빠 야?",
                    .neutral,
                    t("현지 사람에게 묻기",
                      "호텔 직원은 차 막히는 시간과 날씨를 알아요. 'bagus tidak'보다 'Jam berapa'가 더 쓸모 있어요.",
                      "구체적인 질문은 바로 쓸 수 있는 대답을 끌어내요."),
                    [
                        other(
                            "t6_a",
                            "Pagi-pagi, Pak. Jam enam sudah jalan, biar tidak kena macet.",
                            "아침 일찍이요. 6시에는 출발하셔야 안 막혀요.",
                            "빠기빠기, 빡. 잠 으남 수다 잘란, 비아르 띠닥 끄나 마쯧.",
                            .positive, nil,
                            [
                                me("t6_a1",
                                   "Wah, makasih. Kalau sarapannya belum buka, gimana ya?",
                                   "아, 감사해요. 그럼 조식이 아직 안 열었으면 어떡하죠?",
                                   "와, 마까시. 깔라우 사라빤냐 블룸 부까, 기마나 야?",
                                   .positive,
                                   t("실용적인 문제로 이어 가기",
                                     "조언을 받은 뒤 다음 작은 질문을 하면 대화가 자연스럽게 흘러가요.",
                                     "작은 질문이 이어지면 호텔 직원과 관계가 쌓여요.")),
                                me("t6_a2",
                                   "Siap, jam enam. Bapak sendiri sudah pernah ke sana?",
                                   "네, 6시요. 혹시 직접 가 보신 적 있으세요?",
                                   "시압, 잠 으남. 바빡 슨디리 수다 쁘르나 끄 사나?",
                                   .positive,
                                   t("되물어 보기",
                                     "상대의 경험을 물으면 질문과 대답이 대화로 바뀌어요.",
                                     "사람들은 대답만 할 때보다 이야기해 달라고 할 때 훨씬 마음을 열어요."))
                            ]
                        ),
                        other(
                            "t6_b",
                            "Tergantung cuaca, Pak. Besok kabarnya hujan.",
                            "날씨에 달렸어요. 내일 비 온다고 하던데요.",
                            "뜨르간뚱 쭈아짜, 빡. 베속 까바르냐 후잔.",
                            .neutral, nil,
                            [
                                me("t6_b1",
                                   "Kalau hujan, ada tempat lain yang bagus di dekat sini?",
                                   "비가 오면 이 근처에 갈 만한 다른 곳이 있을까요?",
                                   "깔라우 후잔, 아다 뜸빳 라인 양 바구스 디 드깟 시니?",
                                   .positive,
                                   t("대비책 마련하기",
                                     "대답이 확실하지 않을 때는 확답이 아니라 대안을 물어보세요.",
                                     "직원도 도울 수 있고, 내 계획도 살아 있어요.")),
                                me("t6_b2",
                                   "Yah, padahal sudah jauh-jauh ke sini.",
                                   "아휴, 이렇게 멀리까지 왔는데.",
                                   "야, 빠다할 수다 자우자우 끄 시니.",
                                   .negative,
                                   t("엉뚱한 사람에게 불평하기",
                                     "날씨는 직원 탓이 아니에요. 불평하면 도움이 되던 대화가 닫혀요.",
                                     "실망은 질문으로 바꿀 때 더 쓸모 있어요."))
                            ]
                        )
                    ]
                )
            )
        ]
    )
}

// ─────────────────────────────────────────────────
// MARK: Course 2 — Hari Pertama Masuk Kantor (첫 출근 날)
// ─────────────────────────────────────────────────
extension JourneyData {
    static let firstWorkDay = JourneyCourse(
        id: "work-firstday",
        title: "Hari Pertama Masuk Kantor",
        titleKo: "첫 출근 날",
        description: "출근길 오젝 기사부터 퇴근 인사까지, 자카르타 사무실에서의 하루",
        emoji: "🏢",
        difficulty: .intermediate,
        weekdays: [2, 3, 4, 5, 6],
        dayLabelKo: "평일 · 월–금",
        stops: [
            // ── 07:30 출근길
            stop(
                id: "work-01", seed: 201, time: "07:30", emoji: "🛵",
                place: "Ojek Online", placeKo: "오젝 출근길",
                situation: "오토바이 뒷자리에서 기사님과 나누는 짧은 대화.",
                transit: "🛵 사무실까지 20분",
                root: other(
                    "w1_root",
                    "Pagi, Mas. Ke kantor di Sudirman ya?",
                    "안녕하세요. 수디르만 사무실로 가시죠?",
                    "빠기, 마스. 끄 깐또르 디 수디르만 야?",
                    .neutral,
                    t("목적지 확인하기",
                      "기사님이 보통 먼저 인사해요. 출발하기 전에 목적지를 분명히 확인하세요.",
                      "아침에 목적지를 잘못 말하면 첫날이 엉망이 될 수 있어요."),
                    [
                        me(
                            "w1_a",
                            "Iya betul, Pak. Hari ini hari pertama saya kerja di sana.",
                            "네 맞아요. 오늘 거기 첫 출근이에요.",
                            "이야 브뚤, 빡. 하리 이니 하리 쁘르따마 사야 끄르자 디 사나.",
                            .positive,
                            t("작은 사정 나누기",
                              "나에 대한 한 문장이 가는 내내 따뜻한 대화를 불러와요.",
                              "짧은 개인 이야기를 들으면 상대도 함께 기뻐하며 잘되길 빌어 줘요."),
                            [
                                other("w1_a1",
                                      "Wah, hari pertama! Semoga lancar ya. Saya lewat jalan tikus biar cepat.",
                                      "와, 첫 출근이시구나! 잘 되시길요. 지름길로 빨리 갈게요.",
                                      "와, 하리 쁘르따마! 스모가 란짜르 야. 사야 레왓 잘란 띠꾸스 비아르 쯔빳.",
                                      .positive),
                                other("w1_a2",
                                      "Selamat ya, Mas! Nanti saya turunkan pas di depan lobinya.",
                                      "축하드려요! 로비 바로 앞에 내려 드릴게요.",
                                      "슬라맛 야, 마스! 난띠 사야 뚜룬깐 빠스 디 드빤 로비냐.",
                                      .positive)
                            ]
                        ),
                        me(
                            "w1_b",
                            "Iya, Pak. Kira-kira berapa lama sampai sana?",
                            "네. 거기까지 얼마나 걸릴까요?",
                            "이야, 빡. 끼라끼라 브라빠 라마 삼빠이 사나?",
                            .neutral,
                            t("걸리는 시간 묻기",
                              "실용적인 질문도 충분히 공손하고 쓸모 있어요. 바쁠 때는 더 그래요.",
                              "정말 늦기 전에 계획을 조정할 수 있어요."),
                            [
                                other("w1_b1",
                                      "Kalau lancar dua puluh menit. Tapi jam segini biasanya macet.",
                                      "안 막히면 20분이요. 근데 이 시간엔 보통 막혀요.",
                                      "깔라우 란짜르 두아 뿔루 므닛. 따삐 잠 스기니 비아사냐 마쯧.",
                                      .neutral),
                                other("w1_b2",
                                      "Wah, kurang tahu, Mas. Tergantung macetnya.",
                                      "글쎄요, 잘 모르겠네요. 막히는 거 봐서요.",
                                      "와, 꾸랑 따우, 마스. 뜨르간뚱 마쯧냐.",
                                      .negative)
                            ]
                        )
                    ]
                )
            ),

            // ── 08:20 로비
            stop(
                id: "work-02", seed: 202, time: "08:20", emoji: "🛗",
                place: "Resepsionis Kantor", placeKo: "사무실 로비",
                situation: "출입 카드가 아직 없습니다. 리셉션에 상황을 설명해요.",
                transit: "🛗 엘리베이터로 12층까지",
                root: me(
                    "w2_root",
                    "Selamat pagi. Saya karyawan baru, hari ini mulai masuk.",
                    "안녕하세요. 신입사원인데 오늘부터 출근합니다.",
                    "슬라맛 빠기. 사야 까르야완 바루, 하리 이니 물라이 마숙.",
                    .neutral,
                    t("내가 누구인지 밝히기",
                      "로비에서는 무엇을 부탁하기 전에 내가 누구인지 먼저 말하세요.",
                      "프런트 직원이 짐작할 필요 없이 바로 안내할 수 있어요."),
                    [
                        other(
                            "w2_a",
                            "Selamat pagi! Namanya siapa ya? Saya cek dulu kartu aksesnya.",
                            "안녕하세요! 성함이 어떻게 되세요? 출입 카드 확인해 볼게요.",
                            "슬라맛 빠기! 나마냐 시아빠 야? 사야 쩩 둘루 까르뚜 악세스냐.",
                            .positive, nil,
                            [
                                me("w2_a1",
                                   "Kim Minjun, dari tim marketing. Terima kasih ya, Mbak.",
                                   "김민준이고요, 마케팅팀이에요. 감사합니다.",
                                   "낌 민준, 다리 띰 마르께띵. 뜨리마 까시 야, 음박.",
                                   .positive,
                                   t("이름 + 팀",
                                     "팀을 말하면 사람들이 내일도, 모레도 나를 기억하기 쉬워요.",
                                     "기억하기 쉬운 소개는 새 회사에서 더 빨리 친해지게 해요.")),
                                me("w2_a2",
                                   "Kim Minjun. Tim marketing di lantai berapa ya?",
                                   "김민준이요. 마케팅팀은 몇 층인가요?",
                                   "낌 민준. 띰 마르께띵 디 란따이 브라빠 야?",
                                   .neutral,
                                   t("길도 함께 묻기",
                                     "대답과 질문을 함께 하면 여러 번 오갈 필요가 없어요.",
                                     "효율적이고, 프런트 직원은 길잡이로 믿어 준다고 느껴요."))
                            ]
                        ),
                        other(
                            "w2_b",
                            "Kartu aksesnya belum jadi, Pak. Isi buku tamu dulu ya.",
                            "출입 카드가 아직 안 나왔어요. 방문록 먼저 작성해 주세요.",
                            "까르뚜 악세스냐 블룸 자디, 빡. 이시 부꾸 따무 둘루 야.",
                            .neutral, nil,
                            [
                                me("w2_b1",
                                   "Baik, saya isi. Kalau sudah jadi, saya ambil di sini juga?",
                                   "네, 작성할게요. 카드 나오면 여기서 받으면 되나요?",
                                   "바익, 사야 이시. 깔라우 수다 자디, 사야 암빌 디 시니 주가?",
                                   .positive,
                                   t("규칙을 따르고 다음 단계 확인하기",
                                     "절차를 받아들이고 다음 단계를 확인하면 함께 일하기 편한 사람이라는 게 보여요.",
                                     "'함께 일하기 편한 사람'이라는 인상은 바로 첫날에 생겨요.")),
                                me("w2_b2",
                                   "Hari pertama kok kartunya belum siap?",
                                   "첫날인데 카드가 아직 준비가 안 됐다고요?",
                                   "하리 쁘르따마 꼭 까르뚜냐 블룸 시압?",
                                   .negative,
                                   t("안내 데스크 직원 탓하지 않기",
                                     "출입 카드를 만드는 건 프런트 직원이 아니에요. 여기서 불평해도 아무것도 빨라지지 않아요.",
                                     "회사에서 첫인상은 생각보다 훨씬 빨리 퍼져요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 09:00 팀 소개
            stop(
                id: "work-03", seed: 203, time: "09:00", emoji: "👋",
                place: "Perkenalan Tim", placeKo: "팀 자기소개",
                situation: "팀원들 앞에서 첫인사를 합니다. 15초가 승부예요.",
                transit: "💻 오전 업무 3시간",
                root: me(
                    "w3_root",
                    "Halo semuanya, saya Minjun. Mulai hari ini bergabung di tim ini.",
                    "안녕하세요 여러분, 민준입니다. 오늘부터 이 팀에 합류했어요.",
                    "할로 스무아냐, 사야 민준. 물라이 하리 이니 브르가붕 디 띰 이니.",
                    .neutral,
                    t("15초 자기소개",
                      "이름, 역할, 그리고 따뜻한 한 문장. 그보다 길게 하지 마세요.",
                      "짧은 소개는 기억하기 쉽고 분위기를 긴장시키지 않아요."),
                    [
                        other(
                            "w3_a",
                            "Halo Minjun! Sudah lama di Indonesia?",
                            "안녕하세요 민준 씨! 인도네시아 오신 지 오래됐어요?",
                            "할로 민준! 수다 라마 디 인도네시아?",
                            .positive, nil,
                            [
                                me("w3_a1",
                                   "Baru tiga bulan. Bahasa saya masih belajar, mohon dibantu ya.",
                                   "이제 3개월이요. 언어는 아직 배우는 중이라 많이 도와주세요.",
                                   "바루 띠가 불란. 바하사 사야 마시 블라자르, 모혼 디반뚜 야.",
                                   .positive,
                                   t("부족함을 밝게 인정하기",
                                     "배우는 중이라고 털어놓으면 동료가 평가하는 사람이 아니라 가르쳐 주는 사람이 돼요.",
                                     "사람들은 자기 부족함에 솔직한 사람을 돕고 싶어 해요.")),
                                me("w3_a2",
                                   "Baru tiga bulan. Kalau ada tempat makan enak dekat sini, kasih tahu ya!",
                                   "3개월 됐어요. 근처에 맛집 있으면 알려 주세요!",
                                   "바루 띠가 불란. 깔라우 아다 뜸빳 마깐 에낙 드깟 시니, 까시 따우 야!",
                                   .positive,
                                   t("다음 대화의 문 열기",
                                     "음식에 대한 질문은 거의 항상 긴 대답을 불러와요.",
                                     "동료가 나를 데려갈 쉬운 핑계를 만들어 주는 거예요."))
                            ]
                        ),
                        other(
                            "w3_b",
                            "Halo. Nanti file-file tim saya kirim ya.",
                            "안녕하세요. 팀 자료는 이따 보내 드릴게요.",
                            "할로. 난띠 필파일 띰 사야 끼림 야.",
                            .neutral, nil,
                            [
                                me("w3_b1",
                                   "Terima kasih banyak. Kalau saya bingung, boleh tanya-tanya?",
                                   "정말 감사합니다. 헷갈리면 여쭤봐도 될까요?",
                                   "뜨리마 까시 바냑. 깔라우 사야 빙웅, 볼레 따냐따냐?",
                                   .positive,
                                   t("질문해도 되는지 묻기",
                                     "처음에 질문해도 되는지 물어 두면 나중에 하는 질문이 자연스러워져요.",
                                     "동료는 귀찮아하기보다 도울 준비를 하게 돼요.")),
                                me("w3_b2",
                                   "Oke, siap.",
                                   "네, 알겠습니다.",
                                   "오께, 시압.",
                                   .negative,
                                   t("너무 짧은 대답",
                                     "'Siap'만 하면 대화가 첫 문장에서 끝나 버려요.",
                                     "첫날에는 한 문장을 더하는 게 아주 중요해요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 12:00 점심
            stop(
                id: "work-04", seed: 204, time: "12:00", emoji: "🍛",
                place: "Makan Siang Bareng", placeKo: "팀 점심 초대",
                situation: "동료가 점심을 같이 먹자고 합니다. 첫 초대예요.",
                transit: "☕ 오후 업무",
                root: other(
                    "w4_root",
                    "Minjun, makan siang bareng yuk. Mau makan apa?",
                    "민준 씨, 점심 같이 먹어요. 뭐 먹고 싶어요?",
                    "민준, 마깐 시앙 바렝 유. 마우 마깐 아빠?",
                    .positive,
                    t("첫 제안",
                      "첫날 점심 제안은 받아들여졌다는 신호예요. 반갑게 대답하세요.",
                      "첫 제안을 거절하면 거리를 두고 싶다는 뜻으로 받아들여지기 쉬워요."),
                    [
                        me(
                            "w4_a",
                            "Mau banget! Saya ikut saja, belum tahu tempat di sini.",
                            "완전 좋죠! 여긴 잘 몰라서 따라갈게요.",
                            "마우 방엣! 사야 이꿋 사자, 블룸 따우 뜸빳 디 시니.",
                            .positive,
                            t("일단 따라가고, 고르는 건 나중에",
                              "첫 제안에서는 고르는 걸 제안한 사람에게 맡기는 게 가장 안전하고 친근한 방법이에요.",
                              "제안한 사람은 자기가 좋아하는 곳을 소개할 수 있어 기뻐해요."),
                            [
                                other("w4_a1",
                                      "Oke, kita ke warung padang langganan. Enak dan cepat.",
                                      "좋아요, 단골 빠당 식당 가요. 맛있고 빨라요.",
                                      "오께, 끼따 끄 와룽 빠당 랑가난. 에낙 단 쯔빳.",
                                      .positive),
                                other("w4_a2",
                                      "Kalau begitu coba soto ayam depan gang. Bisa makan pedas?",
                                      "그럼 골목 앞 소또 아얌 어때요? 매운 거 드세요?",
                                      "깔라우 브기뚜 쪼바 소또 아얌 드빤 강. 비사 마깐 쁘다스?",
                                      .positive)
                            ]
                        ),
                        me(
                            "w4_b",
                            "Boleh. Tapi saya tidak makan daging babi, tidak apa-apa ya?",
                            "좋아요. 그런데 제가 돼지고기를 안 먹는데 괜찮을까요?",
                            "볼레. 따삐 사야 띠닥 마깐 다깅 바비, 띠닥 아빠아빠 야?",
                            .neutral,
                            t("못 먹는 음식은 미리 말하기",
                              "처음부터 못 먹는 음식을 말하면 오히려 모두가 편해져요.",
                              "음식이 다 차려진 뒤보다 지금 말하는 게 훨씬 나아요."),
                            [
                                other("w4_b1",
                                      "Oh santai, di sini kebanyakan ayam sama ikan kok.",
                                      "아 괜찮아요, 여긴 대부분 닭이랑 생선이에요.",
                                      "오 산따이, 디 시니 끄바냐깐 아얌 사마 이깐 꼭.",
                                      .positive),
                                other("w4_b2",
                                      "Oke, nanti kita cari yang halal saja ya.",
                                      "네, 그럼 할랄 되는 데로 찾아볼게요.",
                                      "오께, 난띠 끼따 짜리 양 할랄 사자 야.",
                                      .neutral)
                            ]
                        )
                    ]
                )
            ),

            // ── 15:00 탕비실
            stop(
                id: "work-05", seed: 205, time: "15:00", emoji: "☕",
                place: "Pantry Kantor", placeKo: "탕비실 커피",
                situation: "커피를 내리던 동료와 마주쳤습니다. 30초짜리 스몰토크.",
                transit: "💻 마감 업무 3시간",
                root: me(
                    "w5_root",
                    "Kopinya harum banget. Bikin sendiri atau beli?",
                    "커피 향 좋네요. 직접 내리신 거예요, 아니면 사 오신 거예요?",
                    "꼬삐냐 하룸 방엣. 비낀 슨디리 아따우 블리?",
                    .neutral,
                    t("눈앞의 물건에서 시작하기",
                      "스몰토크는 상대가 지금 하고 있는 것에서 시작하는 게 가장 쉬워요.",
                      "함께 보고 있는 주제는 절대 억지스럽게 느껴지지 않아요."),
                    [
                        other(
                            "w5_a",
                            "Bikin sendiri. Kopi Gayo, mau coba?",
                            "직접 내렸어요. 가요 커피인데 드셔 볼래요?",
                            "비낀 슨디리. 꼬삐 가요, 마우 쪼바?",
                            .positive, nil,
                            [
                                me("w5_a1",
                                   "Boleh! Saya belum pernah coba kopi Aceh. Pahitnya kuat ya?",
                                   "좋죠! 아쩨 커피는 처음이에요. 쓴맛이 강한가요?",
                                   "볼레! 사야 블룸 쁘르나 쪼바 꼬삐 아쩨. 빠힛냐 꾸앗 야?",
                                   .positive,
                                   t("호기심 보이기",
                                     "상대가 좋아하는 것에 대해 자세히 물으면 대화가 저절로 굴러가요.",
                                     "사람들은 진심으로 들어 주는 사람에게 취미를 설명하는 걸 좋아해요.")),
                                me("w5_a2",
                                   "Mau. Besok saya bawa teh dari Korea, kita tukar ya.",
                                   "네. 내일은 제가 한국 차 가져올게요, 바꿔 먹어요.",
                                   "마우. 베속 사야 바와 떼 다리 꼬레아, 끼따 뚜까르 야.",
                                   .positive,
                                   t("나도 무언가 돌려주기",
                                     "작은 주고받음을 약속하면 내일 다시 만날 이유가 생겨요.",
                                     "회사에서의 관계는 지켜진 작은 약속들로 자라나요."))
                            ]
                        ),
                        other(
                            "w5_b",
                            "Beli di bawah. Kopi di pantry kurang enak soalnya.",
                            "아래층에서 샀어요. 탕비실 커피는 별로라서요.",
                            "블리 디 바와. 꼬삐 디 빤뜨리 꾸랑 에낙 소알냐.",
                            .neutral, nil,
                            [
                                me("w5_b1",
                                   "Oh gitu. Kapan-kapan tunjukkan tempatnya dong.",
                                   "아 그렇군요. 언제 한번 그 가게 알려 주세요.",
                                   "오 기뚜. 까빤까빤 뚠죽깐 뜸빳냐 동.",
                                   .positive,
                                   t("정보를 약속으로 바꾸기",
                                     "어떤 정보든 다음에 함께 갈 이유로 만들 수 있어요.",
                                     "이런 가벼운 제안은 격식 있는 제안보다 훨씬 받아들이기 쉬워요.")),
                                me("w5_b2",
                                   "Oh, begitu ya.",
                                   "아, 그렇군요.",
                                   "오, 브기뚜 야.",
                                   .negative,
                                   t("막다른 길",
                                     "이렇게 짧은 반응은 상대가 이야기를 멈추게 만들어요.",
                                     "스몰토크가 끊기는 건 주제 때문이 아니라 반응 때문이에요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 18:00 퇴근
            stop(
                id: "work-06", seed: 206, time: "18:00", emoji: "🚪",
                place: "Pulang Kantor", placeKo: "퇴근 인사",
                situation: "아직 남아 있는 동료들 앞에서 먼저 나가야 합니다.",
                transit: nil,
                root: me(
                    "w6_root",
                    "Saya duluan ya. Terima kasih untuk hari ini.",
                    "저 먼저 가 볼게요. 오늘 감사했습니다.",
                    "사야 둘루안 야. 뜨리마 까시 운뚝 하리 이니.",
                    .neutral,
                    t("고맙다고 하며 퇴근 인사하기",
                      "인도네시아에서는 아직 일하는 사람에게 인사 없이 가면 차갑게 느껴져요. 고맙다고 말하세요.",
                      "마지막 한마디가 사람들이 나에 대해 가져가는 인상을 정해요."),
                    [
                        other(
                            "w6_a",
                            "Hati-hati di jalan! Besok kita lanjut ya.",
                            "조심히 가세요! 내일 이어서 해요.",
                            "하띠하띠 디 잘란! 베속 끼따 란줏 야.",
                            .positive, nil,
                            [
                                me("w6_a1",
                                   "Siap, sampai besok. Selamat malam!",
                                   "네, 내일 봬요. 좋은 밤 되세요!",
                                   "시압, 삼빠이 베속. 슬라맛 말람!",
                                   .positive,
                                   t("내일 보자는 말로 마무리하기",
                                     "'Sampai besok'은 이곳이 편하고 꼭 다시 온다는 신호예요.",
                                     "따뜻한 마무리가 둘째 날을 훨씬 쉽게 만들어 줘요.")),
                                me("w6_a2",
                                   "Makasih banyak. Hari pertama jadi tidak canggung karena kalian.",
                                   "정말 감사해요. 여러분 덕분에 첫날이 어색하지 않았어요.",
                                   "마까시 바냑. 하리 쁘르따마 자디 띠닥 짱궁 까르나 깔리안.",
                                   .positive,
                                   t("도와준 사람 이름 말하기",
                                     "누가 도와줬는지 말하는 게 일반적인 감사보다 훨씬 인상적이에요.",
                                     "사람들은 작은 도움도 고마워하는 사람을 기억해요."))
                            ]
                        ),
                        other(
                            "w6_b",
                            "Loh, sudah pulang? Kami masih ada meeting.",
                            "어, 벌써 가세요? 저희는 아직 회의가 있어요.",
                            "로, 수다 뿔랑? 까미 마시 아다 미띵.",
                            .neutral, nil,
                            [
                                me("w6_b1",
                                   "Iya, hari ini saya duluan. Kalau ada yang bisa saya bantu, kabari ya.",
                                   "네, 오늘은 먼저 갈게요. 도울 일 있으면 말씀해 주세요.",
                                   "이야, 하리 이니 사야 둘루안. 깔라우 아다 양 비사 사야 반뚜, 까바리 야.",
                                   .positive,
                                   t("미안해하지 않고 퇴근하기",
                                     "제시간에 퇴근하는 걸 사과할 필요는 없어요. 대신 도울 일이 있는지 물어보세요.",
                                     "도움을 제안하면 내 선을 지키면서도 관계를 지킬 수 있어요.")),
                                me("w6_b2",
                                   "Maaf ya, saya pulang duluan...",
                                   "죄송해요, 저 먼저 들어갈게요…",
                                   "마아프 야, 사야 뿔랑 둘루안…",
                                   .negative,
                                   t("지나친 사과",
                                     "당연한 일에 사과하면 자신감 없어 보여요.",
                                     "동료도 내가 뭔가 잘못하고 있다고 느낄 수 있어요."))
                            ]
                        )
                    ]
                )
            )
        ]
    )
}

// ─────────────────────────────────────────────────
// MARK: Course 3 — Akhir Pekan di Kampung (동네에서 보내는 주말)
// ─────────────────────────────────────────────────
extension JourneyData {
    static let weekendDay = JourneyCourse(
        id: "weekend-kampung",
        title: "Akhir Pekan di Kampung",
        titleKo: "동네에서 보내는 주말",
        description: "이웃 인사부터 야시장까지, 현지에 사는 사람의 하루",
        emoji: "🏘️",
        difficulty: .beginner,
        weekdays: [7, 1],
        dayLabelKo: "주말 · 토–일",
        stops: [
            // ── 08:00 이웃
            stop(
                id: "week-01", seed: 301, time: "08:00", emoji: "🌤️",
                place: "Tetangga Depan Rumah", placeKo: "집 앞 이웃",
                situation: "대문을 나서자마자 이웃이 '어디 가?'라고 묻습니다.",
                transit: "🚶 시장까지 도보 10분",
                root: other(
                    "k1_root",
                    "Pagi! Mau ke mana pagi-pagi begini?",
                    "안녕! 이 아침부터 어디 가요?",
                    "빠기! 마우 끄 마나 빠기빠기 브기니?",
                    .neutral,
                    t("'Mau ke Mana?'의 뜻",
                      "캐묻는 게 아니라 인도네시아 특유의 인사예요. 자세히 말할 필요 없이 편하게 대답하세요.",
                      "이 말을 오해해서 많은 외국인이 자기도 모르게 마음을 닫은 사람처럼 보여요."),
                    [
                        me(
                            "k1_a",
                            "Pagi, Bu! Mau ke pasar sebentar. Ibu sendiri?",
                            "안녕하세요! 시장에 잠깐 다녀오려고요. 어머니는요?",
                            "빠기, 부! 마우 끄 빠사르 스븐따르. 이부 슨디리?",
                            .positive,
                            t("짧게 대답하고 되묻기",
                              "'Mau ke pasar'면 충분해요. 그다음 같은 질문을 돌려주세요.",
                              "묻고 되묻는 흐름이 인도네시아 스몰토크의 기본 리듬이에요."),
                            [
                                other("k1_a1",
                                      "Saya mau nyapu halaman dulu. Kalau ke pasar, sayurnya masih segar jam segini.",
                                      "난 마당 좀 쓸려고요. 이 시간엔 채소가 아직 싱싱해요.",
                                      "사야 마우 냐뿌 할라만 둘루. 깔라우 끄 빠사르, 사유르냐 마시 스가르 잠 스기니.",
                                      .positive),
                                other("k1_a2",
                                      "Wah, kebetulan! Titip cabai satu ons ya, nanti saya ganti.",
                                      "잘됐다! 고추 100g만 사다 줘요, 돈은 나중에 줄게요.",
                                      "와, 끄브뚤란! 띠띱 짜바이 사뚜 온스 야, 난띠 사야 간띠.",
                                      .positive)
                            ]
                        ),
                        me(
                            "k1_b",
                            "Pagi. Ada urusan sedikit.",
                            "안녕하세요. 볼일이 좀 있어서요.",
                            "빠기. 아다 우루산 스디낏.",
                            .negative,
                            t("너무 닫힌 대답",
                              "흐릿한 대답은 이웃에게 말 걸기 싫어한다는 느낌을 줘요.",
                              "동네에서는 닫힌 사람이라는 인상이 아주 오래가요."),
                            [
                                other("k1_b1",
                                      "Oh, ya sudah. Hati-hati ya.",
                                      "아, 그래요. 조심해서 다녀와요.",
                                      "오, 야 수다. 하띠하띠 야.",
                                      .neutral),
                                other("k1_b2",
                                      "Oh... iya, silakan.",
                                      "아… 네, 다녀오세요.",
                                      "오… 이야, 실라깐.",
                                      .negative)
                            ]
                        )
                    ]
                )
            ),

            // ── 09:30 시장
            stop(
                id: "week-02", seed: 302, time: "09:30", emoji: "🥬",
                place: "Pasar Tradisional", placeKo: "재래시장 흥정",
                situation: "망고 값을 깎아야 합니다. 흥정도 대화예요.",
                transit: "🚶 이발소까지 5분",
                root: me(
                    "k2_root",
                    "Bu, mangganya berapa sekilo?",
                    "아주머니, 망고 1kg에 얼마예요?",
                    "부, 망가냐 브라빠 스낄로?",
                    .neutral,
                    t("먼저 'Bu'나 'Pak'으로 부르기",
                      "값을 묻기 전에 존칭으로 상인을 부르는 것이 시장의 불문율이에요.",
                      "존칭으로 부르면 처음 부르는 값이 바로 내려가는 일이 많아요."),
                    [
                        other(
                            "k2_a",
                            "Tiga puluh ribu sekilo, Kak. Manis-manis ini.",
                            "1kg에 3만 루피아예요. 다 달아요.",
                            "띠가 뿔루 리부 스낄로, 깍. 마니스마니스 이니.",
                            .positive, nil,
                            [
                                me("k2_a1",
                                   "Kalau ambil dua kilo, boleh dua puluh lima ribu?",
                                   "2kg 사면 2만 5천에 해 주실 수 있어요?",
                                   "깔라우 암빌 두아 낄로, 볼레 두아 뿔루 리마 리부?",
                                   .positive,
                                   t("이유를 붙여 흥정하기",
                                     "더 많이 사겠다며 흥정하면 짠돌이가 아니라 당연한 일로 들려요.",
                                     "상인은 많이 팔수록 이득이라 내 제안이 말이 된다고 느껴요.")),
                                me("k2_a2",
                                   "Boleh coba satu? Kalau manis saya ambil dua kilo.",
                                   "하나 맛봐도 될까요? 달면 2kg 살게요.",
                                   "볼레 쪼바 사뚜? 깔라우 마니스 사야 암빌 두아 낄로.",
                                   .positive,
                                   t("먼저 맛보게 해 달라고 하기",
                                     "맛보게 해 달라는 건 시장에서 흔한 일이지, 부끄러운 일이 아니에요.",
                                     "맛보는 순간 덕분에 상인이 나를 손님으로 기억해요."))
                            ]
                        ),
                        other(
                            "k2_b",
                            "Lagi mahal, Kak. Hujan terus soalnya.",
                            "요즘 비싸요. 비가 계속 와서요.",
                            "라기 마할, 깍. 후잔 뜨루스 소알냐.",
                            .neutral, nil,
                            [
                                me("k2_b1",
                                   "Iya ya, musim hujan semuanya naik. Yang lagi murah apa, Bu?",
                                   "그러게요, 우기엔 다 오르네요. 지금 싼 건 뭐예요?",
                                   "이야 야, 무심 후잔 스무아냐 나익. 양 라기 무라 아빠, 부?",
                                   .positive,
                                   t("처지에 함께 공감하기",
                                     "흥정하기 전에 상인의 푸념에 맞장구치면 같은 편처럼 느껴져요.",
                                     "동병상련이 딱딱한 흥정보다 훨씬 효과적이에요.")),
                                me("k2_b2",
                                   "Mahal amat. Di sebelah lebih murah.",
                                   "너무 비싸요. 옆집이 더 싸던데.",
                                   "마할 아맛. 디 스블라 르비 무라.",
                                   .negative,
                                   t("상인 앞에서 비교하지 않기",
                                     "옆 가게를 말하면 흥정이 아니라 도전처럼 들려요.",
                                     "상인이 나에게 가장 좋은 값을 주기 싫어져요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 11:30 이발소
            stop(
                id: "week-03", seed: 303, time: "11:30", emoji: "💈",
                place: "Barbershop", placeKo: "동네 이발소",
                situation: "머리를 자릅니다. 말이 안 통하면 되돌릴 수 없어요.",
                transit: "🚶 와룽까지 3분",
                difficulty: .intermediate,
                root: me(
                    "k3_root",
                    "Mas, potong rambut ya. Rapikan saja, jangan terlalu pendek.",
                    "머리 좀 잘라 주세요. 다듬기만 하고 너무 짧게는 말고요.",
                    "마스, 뽀똥 람붓 야. 라삐깐 사자, 장안 뜨를랄루 뻰덱.",
                    .neutral,
                    t("스타일 이름 말고 한계를 말하기",
                      "'Jangan terlalu pendek'이 뜻이 다르게 통할 수 있는 스타일 이름보다 안전해요.",
                      "분명한 한계를 말해 두면 그날 바로잡을 수 없는 실망을 막을 수 있어요."),
                    [
                        other(
                            "k3_a",
                            "Siap. Sampingnya dinaikkan sedikit boleh?",
                            "네. 옆머리는 조금 올려도 될까요?",
                            "시압. 삼삥냐 디나이깐 스디낏 볼레?",
                            .positive, nil,
                            [
                                me("k3_a1",
                                   "Boleh, tapi jangan pakai mesin ya. Pakai gunting saja.",
                                   "네, 근데 바리캉은 쓰지 마세요. 가위로만요.",
                                   "볼레, 따삐 장안 빠까이 므신 야. 빠까이 군띵 사자.",
                                   .positive,
                                   t("동의 + 조건 하나",
                                     "전문가의 제안을 받아들이면서 중요한 것 하나는 지키는 게 가장 좋은 절충이에요.",
                                     "까다롭게 들리지 않으면서 원하는 결과를 얻을 수 있어요.")),
                                me("k3_a2",
                                   "Terserah Mas saja, yang penting rapi.",
                                   "알아서 해 주세요, 단정하기만 하면 돼요.",
                                   "뜨르스라 마스 사자, 양 쁜띵 라삐.",
                                   .negative,
                                   t("완전히 맡겨 버리기",
                                     "'Terserah'는 편하긴 하지만, 결과가 상상과 많이 다를 수 있어요.",
                                     "되돌릴 수 없는 서비스라면 한계를 적어도 하나는 말하세요."))
                            ]
                        ),
                        other(
                            "k3_b",
                            "Antre dua orang dulu ya, sekitar dua puluh menit.",
                            "앞에 두 분 계세요, 20분쯤 걸려요.",
                            "안뜨레 두아 오랑 둘루 야, 스끼따르 두아 뿔루 므닛.",
                            .neutral, nil,
                            [
                                me("k3_b1",
                                   "Oke, saya tunggu. Biasanya ramai jam segini ya?",
                                   "네, 기다릴게요. 이 시간엔 원래 붐비나요?",
                                   "오께, 사야 뚱구. 비아사냐 라마이 잠 스기니 야?",
                                   .positive,
                                   t("기다리는 시간에 이야기 나누기",
                                     "기다리는 시간은 버리는 시간이 아니라 스몰토크하기 가장 좋은 기회예요.",
                                     "편한 대화 덕분에 그냥 대기 손님이 아니라 기억에 남는 손님이 돼요.")),
                                me("k3_b2",
                                   "Wah, lama. Saya balik lagi nanti deh.",
                                   "오래 걸리네요. 나중에 다시 올게요.",
                                   "와, 라마. 사야 발릭 라기 난띠 데.",
                                   .negative,
                                   t("언제 올지 말하지 않고 떠나기",
                                     "잠깐 다녀와도 괜찮지만, 언제 돌아올지는 말하세요.",
                                     "시간을 말하지 않으면 이발사가 내 순서를 남겨 둘 수 없어요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 13:00 와룽
            stop(
                id: "week-04", seed: 304, time: "13:00", emoji: "🍢",
                place: "Warung Makan", placeKo: "동네 와룽 점심",
                situation: "반찬 이름을 모릅니다. 물어보는 것도 대화의 시작이에요.",
                transit: "🛵 카페까지 10분",
                root: other(
                    "k4_root",
                    "Makan di sini atau bungkus, Kak?",
                    "여기서 드세요, 아니면 포장이세요?",
                    "마깐 디 시니 아따우 붕꾸스, 깍?",
                    .neutral,
                    t("정해진 두 가지 선택",
                      "와룽에서 첫 질문은 거의 항상 이거예요. 들어가기 전에 대답을 준비해 두세요.",
                      "빠르게 대답하면 와룽 줄도 잘 줄어들고 나도 긴장하지 않아요."),
                    [
                        me(
                            "k4_a",
                            "Makan di sini. Sayur yang itu apa ya, Bu?",
                            "여기서 먹을게요. 저 나물은 뭐예요?",
                            "마깐 디 시니. 사유르 양 이뚜 아빠 야, 부?",
                            .positive,
                            t("음식 이름 묻기",
                              "음식 이름을 묻는 게 와룽에서 대화를 시작하는 가장 쉬운 방법이에요.",
                              "와룽 주인은 직접 만든 음식을 자랑스럽게 설명해 줘요."),
                            [
                                other("k4_a1",
                                      "Itu sayur asem. Cocok sama ikan asin, mau coba?",
                                      "그건 사유르 아슴이에요. 자반 생선이랑 잘 어울려요, 드셔 볼래요?",
                                      "이뚜 사유르 아슴. 쪼쪽 사마 이깐 아신, 마우 쪼바?",
                                      .positive),
                                other("k4_a2",
                                      "Oh itu tumis kangkung. Baru matang tadi, masih hangat.",
                                      "아 그건 깡꿍 볶음이에요. 방금 해서 아직 따뜻해요.",
                                      "오 이뚜 뚜미스 깡꿍. 바루 마땅 따디, 마시 항앗.",
                                      .positive)
                            ]
                        ),
                        me(
                            "k4_b",
                            "Bungkus saja ya, nasi ayam satu.",
                            "포장해 주세요, 나시 아얌 하나요.",
                            "붕꾸스 사자 야, 나시 아얌 사뚜.",
                            .neutral,
                            t("간단한 주문도 친근하게",
                              "정말 바쁘다면 짧게 주문해도 괜찮아요. 끝에 'ya'를 붙이세요.",
                              "작은 말 하나가 명령을 부탁으로 바꿔 줘요."),
                            [
                                other("k4_b1",
                                      "Baik, nasi ayam satu. Pedasnya berapa?",
                                      "네, 나시 아얌 하나요. 맵기는 어느 정도로요?",
                                      "바익, 나시 아얌 사뚜. 쁘다스냐 브라빠?",
                                      .neutral),
                                other("k4_b2",
                                      "Siap, tunggu lima menit ya, Kak.",
                                      "알겠습니다, 5분만 기다려 주세요.",
                                      "시압, 뚱구 리마 므닛 야, 깍.",
                                      .neutral)
                            ]
                        )
                    ]
                )
            ),

            // ── 15:30 카페
            stop(
                id: "week-05", seed: 305, time: "15:30", emoji: "☕",
                place: "Kafe", placeKo: "카페에서 친구 만나기",
                situation: "약속에 늦었습니다. 첫 마디로 분위기가 정해져요.",
                transit: "🌇 야시장까지 저녁 산책",
                difficulty: .intermediate,
                root: me(
                    "k5_root",
                    "Maaf ya, aku telat. Tadi macet parah.",
                    "미안, 늦었어. 아까 엄청 막혔어.",
                    "마아프 야, 아꾸 뜰랏. 따디 마쯧 빠라.",
                    .neutral,
                    t("사과 + 짧은 이유",
                      "이유는 한 문장이면 충분해요. 길게 설명하면 오히려 분위기가 무거워져요.",
                      "친구는 교통 상황 보고가 아니라 얼른 이야기를 시작하고 싶어 해요."),
                    [
                        other(
                            "k5_a",
                            "Santai, aku juga baru sampai. Sudah pesan?",
                            "괜찮아, 나도 방금 왔어. 주문했어?",
                            "산따이, 아꾸 주가 바루 삼빠이. 수다 쁘산?",
                            .positive, nil,
                            [
                                me("k5_a1",
                                   "Belum. Kamu mau apa? Kali ini aku yang traktir.",
                                   "아직. 뭐 마실래? 오늘은 내가 살게.",
                                   "블룸. 까무 마우 아빠? 깔리 이니 아꾸 양 뜨락띠르.",
                                   .positive,
                                   t("가볍게 한턱 제안하기",
                                     "친구를 기다리게 한 뒤 내가 내겠다고 하는 건 작지만 다정한 행동이에요.",
                                     "작은 행동이 소란 없이 미안한 마음을 덮어 줘요.")),
                                me("k5_a2",
                                   "Belum. Di sini yang enak apa? Kamu kan sering ke sini.",
                                   "아직. 여기 뭐가 맛있어? 너 자주 오잖아.",
                                   "블룸. 디 시니 양 에낙 아빠? 까무 깐 스링 끄 시니.",
                                   .positive,
                                   t("친구의 안목에 맡기기",
                                     "친구가 더 잘 안다고 인정하는 건 칭찬처럼 들리지 않는 칭찬이에요.",
                                     "사람들은 친구 앞에서 전문가가 되는 걸 좋아해요."))
                            ]
                        ),
                        other(
                            "k5_b",
                            "Aku sudah nunggu setengah jam, lho.",
                            "나 30분이나 기다렸어.",
                            "아꾸 수다 눙구 스뜽아 잠, 로.",
                            .negative, nil,
                            [
                                me("k5_b1",
                                   "Iya, maaf banget. Lain kali aku berangkat lebih awal.",
                                   "응, 진짜 미안해. 다음엔 더 일찍 나올게.",
                                   "이야, 마아프 방엣. 라인 깔리 아꾸 브랑깟 르비 아왈.",
                                   .positive,
                                   t("변명 없이 인정하기",
                                     "친구가 짜증 나 있으면 먼저 인정하세요. 이유를 더하면 짜증만 길어져요.",
                                     "짧게 인정하는 게 변명보다 훨씬 빨리 분위기를 되돌려요.")),
                                me("k5_b2",
                                   "Kan aku sudah bilang macet. Bukan salahku.",
                                   "막혔다고 말했잖아. 내 잘못 아니야.",
                                   "깐 아꾸 수다 빌랑 마쯧. 부깐 살라꾸.",
                                   .negative,
                                   t("너무 빨리 변명하기",
                                     "짜증에 변명으로 답하면 작은 일이 다툼으로 번져요.",
                                     "친구에게 필요한 건 증거가 아니라 인정이에요."))
                            ]
                        )
                    ]
                )
            ),

            // ── 19:00 야시장
            stop(
                id: "week-06", seed: 306, time: "19:00", emoji: "🎪",
                place: "Pasar Malam", placeKo: "야시장 구경",
                situation: "노점 앞에서 처음 보는 사람과 자연스럽게 말을 섞습니다.",
                transit: nil,
                root: me(
                    "k6_root",
                    "Rame banget ya malam ini. Ada acara apa?",
                    "오늘 밤 진짜 붐비네요. 무슨 행사 있어요?",
                    "라메 방엣 야 말람 이니. 아다 아짜라 아빠?",
                    .neutral,
                    t("함께 느끼는 분위기 이야기하기",
                      "지금 두 사람이 함께 느끼는 것을 말하는 게 가장 자연스러운 시작이에요.",
                      "함께 겪는 경험은 바로 대화의 공통 기반이 돼요."),
                    [
                        other(
                            "k6_a",
                            "Iya, ada pasar malam sampai minggu depan. Sudah coba martabaknya?",
                            "네, 다음 주까지 야시장이에요. 마르따박 드셔 보셨어요?",
                            "이야, 아다 빠사르 말람 삼빠이 밍구 드빤. 수다 쪼바 마르따박냐?",
                            .positive, nil,
                            [
                                me("k6_a1",
                                   "Belum! Yang mana yang paling enak menurut Mas?",
                                   "아직요! 어느 게 제일 맛있어요?",
                                   "블룸! 양 마나 양 빨링 에낙 므누룻 마스?",
                                   .positive,
                                   t("개인적인 추천 부탁하기",
                                     "'Menurut kamu'라고 하면 대답이 나에게만 알려 주는 비밀처럼 느껴져요.",
                                     "개인적인 추천은 거의 항상 이어지는 이야기를 불러와요.")),
                                me("k6_a2",
                                   "Sudah, yang cokelat keju. Antrenya panjang tapi worth it!",
                                   "먹어 봤어요, 초코 치즈요. 줄은 길었지만 그럴 만했어요!",
                                   "수다, 양 쪼끌랏 께주. 안뜨레냐 빤장 따삐 월띳!",
                                   .positive,
                                   t("경험 + 평가 나누기",
                                     "'sudah'에서 멈추지 마세요. 평가를 덧붙여야 상대가 반응할 거리가 생겨요.",
                                     "평가는 상대에게 동의하거나 반박할 거리를 줘요. 둘 다 좋아요."))
                            ]
                        ),
                        other(
                            "k6_b",
                            "Setiap malam Minggu memang begini, Kak.",
                            "토요일 밤은 원래 이래요.",
                            "스띠압 말람 밍구 메망 브기니, 깍.",
                            .neutral, nil,
                            [
                                me("k6_b1",
                                   "Pantas. Kalau mau tidak terlalu penuh, sebaiknya datang jam berapa?",
                                   "그렇군요. 덜 붐빌 때 오려면 몇 시쯤이 좋을까요?",
                                   "빤따스. 깔라우 마우 띠닥 뜨를랄루 쁘누, 스바익냐 다땅 잠 브라빠?",
                                   .positive,
                                   t("현지 정보 캐내기",
                                     "짧은 대답을 실용적인 질문으로 바꾸면 대화가 이어져요.",
                                     "현지 사람은 자기만 아는 '비결'을 나누는 걸 좋아해요.")),
                                me("k6_b2",
                                   "Oh, gitu ya.",
                                   "아, 그렇군요.",
                                   "오, 기뚜 야.",
                                   .negative,
                                   t("빈 반응",
                                     "대화가 멈추는 건 상대가 말이 없어서가 아니라 내가 이어 가지 않아서예요.",
                                     "작은 질문 하나면 꺼져 가는 대화를 언제든 살릴 수 있어요."))
                            ]
                        )
                    ]
                )
            )
        ]
    )
}
