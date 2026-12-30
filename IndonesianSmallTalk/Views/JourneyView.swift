import SwiftUI
import LeeoKit

// MARK: - 요일 이름

extension JourneyData {
    /// 화면 언어의 온전한 요일 이름 (월요일 / Monday …). weekday 는 Calendar 기준 1 = 일요일
    static func weekdayName(_ weekday: Int) -> String {
        let f = DateFormatter()
        f.locale = AppLanguage.isRightToLeft ? .app : Locale(identifier: AppLanguage.native.rawValue)
        return f.standaloneWeekdaySymbols[weekday - 1]
    }
}

// MARK: - Practice Launcher (연습 화면 띄우기 + 완료 기록)

/// 코스 어디서든(홈 배너 / 타임라인 / 주간 시간표) 같은 방식으로 연습을 시작하고,
/// 돌아왔을 때 완료 여부를 기록하기 위한 공용 런처.
@MainActor
final class JourneyLauncher: ObservableObject {
    @Published var showPractice = false
    @Published var showVoicePractice = false
    private(set) var session: PracticeSession?
    private(set) var stopID: String?

    func start(_ stop: JourneyStop, voice: Bool = false) {
        stopID = stop.id
        session = PracticeSession(scenario: stop.scenario)
        if voice { showVoicePractice = true } else { showPractice = true }
    }

    /// 코스에 속하지 않은 장면 (끝내도 코스 진행에 적지 않는다)
    func start(_ scenario: ConversationScenario) {
        stopID = nil
        session = PracticeSession(scenario: scenario)
        showPractice = true
    }

    /// 대화를 끝까지 마쳤을 때만 완료로 기록한다.
    func record(into progress: JourneyProgressStore) {
        guard let session, let stopID else { return }
        guard session.isFinished, session.totalChoices > 0 else { return }
        progress.complete(stopID, score: session.score)
    }
}

private struct JourneyPracticeModifier: ViewModifier {
    @ObservedObject var launcher: JourneyLauncher
    let progress: JourneyProgressStore

    func body(content: Content) -> some View {
        content
            .navigationDestination(isPresented: $launcher.showPractice) {
                if let session = launcher.session {
                    PracticeView(session: session).id(launcher.stopID ?? "")
                }
            }
            .navigationDestination(isPresented: $launcher.showVoicePractice) {
                if let session = launcher.session {
                    VoicePracticeView(session: session).id(launcher.stopID ?? "")
                }
            }
            .onChange(of: launcher.showPractice) { _, shown in
                if !shown { launcher.record(into: progress) }
            }
            .onChange(of: launcher.showVoicePractice) { _, shown in
                if !shown { launcher.record(into: progress) }
            }
    }
}

extension View {
    func journeyPractice(_ launcher: JourneyLauncher, progress: JourneyProgressStore) -> some View {
        modifier(JourneyPracticeModifier(launcher: launcher, progress: progress))
    }
}

// MARK: - Journey Detail (타임테이블)

struct JourneyDetailView: View {
    let course: JourneyCourse
    @EnvironmentObject var progress: JourneyProgressStore

    @StateObject private var launcher = JourneyLauncher()
    @State private var order: StopOrder = .time

    enum StopOrder: String, CaseIterable, Identifiable {
        case time = "시간 순"
        case todo = "안 배운 것"
        var id: String { rawValue }

        var label: String {
            switch self {
            case .time: return String(localized: "시간 순")
            case .todo: return String(localized: "안 배운 것")
            }
        }
    }

    private var doneCount: Int { progress.doneCount(in: course) }

    private var displayedStops: [JourneyStop] {
        switch order {
        case .time:
            return course.stops
        case .todo:
            return course.stops.filter { !progress.isDone($0.id) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                orderPicker
                timeline
                    .leeoPan(order == .time ? 0 : 1)
                whyCard
            }
            .padding(.bottom, 90)
        }
        .background(Brand.paper)
        // 코스 이름은 바로 아래 머리 카드가 말한다
        .navigationBarTitleDisplayMode(.inline)
        .journeyPractice(launcher, progress: progress)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(course.emoji).font(.system(size: 40))
                VStack(alignment: .leading, spacing: 3) {
                    Text(course.titleKo.bidiIsolated)
                        .scaledFont(size: 20, weight: .bold)
                        .foregroundColor(.white)
                        .accessibilityAddTraits(.isHeader)
                    Text(course.dayLabelKo)
                        .scaledFont(size: 17)
                        .foregroundColor(.white.opacity(0.85))
                }
                Spacer(minLength: 0)
            }

            Text(course.description)
                .scaledFont(size: 17)
                .foregroundColor(.white.opacity(0.9))
                .fixedSize(horizontal: false, vertical: true)

            // 글자가 커져 한 줄에 안 들어가면 시간을 윗줄로 올린다.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { timeChip; countChips }
                VStack(alignment: .leading, spacing: 8) {
                    timeChip
                    HStack(spacing: 8) { countChips }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Brand.nilaFill
        )
    }

    private var timeChip: some View { chip(icon: "clock", text: course.timeRange) }

    @ViewBuilder private var countChips: some View {
        chip(icon: "list.bullet", text: String(localized: "\(course.stopCount)개 장면", locale: .app))
        chip(icon: "checkmark.circle", text: String(localized: "\(doneCount)개 배움", locale: .app))
    }

    private func chip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).scaledFont(size: 9, weight: .semibold)
            Text(text).scaledFont(size: 17, weight: .semibold).lineLimit(1)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill(Color.white.opacity(0.2)))
    }

    // MARK: 보기 방식

    private var orderPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("보기", selection: $order) {
                ForEach(StopOrder.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)

            Text(orderHint)
                .scaledFont(size: 17)
                .foregroundColor(Brand.sub)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
    }

    private var orderHint: String {
        switch order {
        case .time: return String(localized: "하루가 흘러가는 순서예요. 어디서 시작해도 됩니다.")
        case .todo:
            let left = course.stops.count - doneCount
            return left == 0 ? String(localized: "이 코스는 다 배웠어요. 다른 코스도 골라 보세요.")
                             : String(localized: "아직 안 배운 \(left)개만 보여주고 있어요.", locale: .app)
        }
    }

    // MARK: Timeline

    private var timeline: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "calendar.day.timeline.left")
                    .scaledFont(size: 12)
                    .foregroundColor(Brand.sub)
                (order == .time ? Text("하루 타임테이블") : Text("골라서 연습하기"))
                    .scaledFont(size: 17, weight: .bold)
                    .foregroundColor(Brand.sub)
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 20)
            .padding(.bottom, 12)

            if displayedStops.isEmpty {
                emptyTodo
            }

            ForEach(Array(displayedStops.enumerated()), id: \.element.id) { idx, stop in
                stopRow(stop, isLast: idx == displayedStops.count - 1)
                if order == .time, let transit = stop.transitNote {
                    transitRow(transit)
                }
            }

        }
    }

    private var emptyTodo: some View {
        VStack(spacing: 8) {
            Text("🎉").font(.system(size: 34))
            Text("이 코스의 \(course.stopCount)개 장면을 모두 배웠어요")
                .scaledFont(size: 17, weight: .bold)
            Text("다른 코스에서 아직 안 배운 장면을 골라 보세요.")
                .scaledFont(size: 17)
                .foregroundColor(Brand.sub)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }




    private func stopRow(_ stop: JourneyStop, isLast: Bool) -> some View {
        let done = progress.isDone(stop.id)
        return HStack(alignment: .top, spacing: 10) {
            Text(stop.time)
                .scaledFont(size: 17, weight: .bold, design: .rounded)
                .foregroundColor(done ? Brand.orangeText : .primary)
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 58, alignment: .trailing)
                .padding(.top, 18)

            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(done ? Brand.orange.opacity(0.18) : Brand.card)
                        .frame(width: 44, height: 44)
                    Circle()
                        .strokeBorder(done ? Brand.orange.opacity(0.5) : Brand.sub.opacity(0.35), lineWidth: 1.5)
                        .frame(width: 44, height: 44)
                    if done {
                        Image(systemName: "checkmark")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(Brand.orangeText)
                    } else {
                        Text(stop.emoji).font(.system(size: 23))
                    }
                }
                .padding(.top, 8)

                if !isLast {
                    Rectangle()
                        .fill(Brand.sub.opacity(0.35))
                        .frame(width: 1.5)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(width: 44)

            stopCard(stop, done: done)
                .padding(.trailing, 18)
                .padding(.bottom, 10)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func stopCard(_ stop: JourneyStop, done: Bool) -> some View {
        HStack(spacing: 0) {
            Button {
                launcher.start(stop)
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(stop.placeKo)
                            .scaledFont(size: 17, weight: .bold)
                            .foregroundColor(Brand.ink)
                        if let score = progress.score(for: stop.id) {
                            Text("\(score)점")
                                .scaledFont(size: 17, weight: .bold)
                                .foregroundColor(Brand.orangeText)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Brand.orange.opacity(0.12))
                                .cornerRadius(4)
                        }
                        Spacer(minLength: 0)
                    }
                    Text(stop.place)
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                    Text(stop.situation)
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider().frame(height: 44)

            Button {
                launcher.start(stop, voice: true)
            } label: {
                Image(systemName: "mic.fill")
                    .scaledFont(size: 15)
                    .foregroundColor(Brand.orangeText)
                    .frame(width: 46)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("음성으로 연습"))
        }
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Brand.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(done ? Brand.orange.opacity(0.35) : Color.clear, lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 1)
        )
    }

    private func transitRow(_ note: String) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Spacer().frame(width: 58)
            VStack(spacing: 0) {
                Rectangle()
                    .fill(Brand.sub.opacity(0.35))
                    .frame(width: 1.5, height: 26)
            }
            .frame(width: 44)

            Text(note)
                .scaledFont(size: 17, weight: .medium)
                .foregroundColor(Brand.sub)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(Brand.chip))
            Spacer(minLength: 0)
        }
        .padding(.bottom, 10)
    }

    // MARK: 왜 순서대로 안 해도 되는가

    private var whyCard: some View {
        JourneyWhyCard()
            .padding(.horizontal, 18)
            .padding(.top, 18)
    }
}

// MARK: - 설득 카드 (순서 없이 배워도 되는 이유)

struct JourneyWhyCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "shuffle")
                    .scaledFont(size: 12, weight: .semibold)
                    .foregroundColor(Brand.nila)
                Text("앞에서부터 안 해도 됩니다")
                    .scaledFont(size: 17, weight: .bold)
            }

            reason("실제 하루도 순서대로 오지 않아요.",
                   "오늘은 식당만 가고, 내일은 이발소만 갑니다. 공항 장면을 몰라도 저녁 식당에서 아무 문제 없어요.")
            reason("장면 하나하나가 독립된 대화예요.",
                   "앞 장면에서 배운 표현을 알아야 풀리는 구조가 아닙니다. 어디를 열어도 첫 마디부터 시작해요.")
            reason("끌리는 장면부터 하면 오래 남아요.",
                   "곧 가 볼 곳, 궁금한 상황부터 고르세요. 관심 있는 대화일수록 잘 안 잊힙니다.")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Brand.card)
        )
    }

    private func reason(_ title: LocalizedStringKey, _ body: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            (Text(verbatim: "· ") + Text(title))
                .scaledFont(size: 17, weight: .semibold)
                .foregroundColor(Brand.ink)
            Text(body)
                .scaledFont(size: 17)
                .foregroundColor(Brand.sub)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 10)
        }
    }
}
