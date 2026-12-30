import SwiftUI
import LeeoKit

// MARK: - 주간 시간표 (배운 것 / 안 배운 것 한눈에)

struct JourneyTimetableView: View {
    @EnvironmentObject var progress: JourneyProgressStore

    @StateObject private var launcher = JourneyLauncher()
    @State private var selectedCell: TimetableCell?
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    private var doneTotal: Int { progress.doneCount(in: JourneyData.allCourses) }
    private var total: Int { progress.totalCount(in: JourneyData.allCourses) }

    /// 시트로 띄울 셀 (요일 × 시간대)
    struct TimetableCell: Identifiable {
        let id: String
        let titleKo: String
        let items: [(course: JourneyCourse, stop: JourneyStop)]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                summary
                grid
                anyDayStrip
                JourneyWhyCard()
                    .padding(.horizontal, 18)
                    .padding(.top, 20)
            }
            .padding(.bottom, 90)
        }
        // 피사계 심도: 칸을 눌러 장면 시트가 뜬 동안 시간표가 뒤로 물러난다
        .leeoDepth(selectedCell != nil)
        .background(Brand.paper)
        .navigationTitle("주간 시간표")
        .navigationBarTitleDisplayMode(.inline)
        .journeyPractice(launcher, progress: progress)
        .sheet(item: $selectedCell) { cell in
            cellSheet(cell)
                .presentationDetents([.height(280), .medium])
        }
    }

    // MARK: 요약

    private var summary: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(doneTotal)")
                    .scaledFont(size: 30, weight: .heavy, design: .rounded)
                    .foregroundColor(Brand.orangeText)
                Text("/ \(total)개 장면을 배웠어요")
                    .scaledFont(size: 17, weight: .semibold)
                    .foregroundColor(Brand.sub)
                Spacer(minLength: 0)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Brand.chip)
                    Capsule()
                        .fill(Brand.orange)
                        .frame(width: total == 0 ? 0 : geo.size.width * Double(doneTotal) / Double(total))
                }
            }
            .frame(height: 6)

            Text("초록 = 배운 장면, 회색 = 아직. 칸을 누르면 그 시간의 장면을 연습해요.")
                .scaledFont(size: 17)
                .foregroundColor(Brand.sub)
        }
        .padding(16)
        .background(Brand.card)
    }

    // MARK: 그리드

    private var grid: some View {
        VStack(spacing: 0) {
            sectionHeader("calendar", "요일 × 시간대")

            VStack(spacing: 4) {
                // 요일 헤더
                HStack(spacing: 4) {
                    Text("")
                        .frame(width: 46)
                    ForEach(JourneyData.weekdayOrder, id: \.self) { wd in
                        Text(JourneyData.weekdayLabel(wd))
                            .scaledFont(size: 17, weight: .medium)
                            .foregroundColor(Brand.sub)
                            .frame(maxWidth: .infinity)
                    }
                }

                ForEach(TimeSlot.allCases) { slot in
                    HStack(spacing: 4) {
                        VStack(spacing: 0) {
                            Text(slot.labelKo)
                                .scaledFont(size: 17, weight: .semibold)
                                .foregroundColor(Brand.ink)
                            Text(slot.rangeLabel)
                                .scaledFont(size: 17)
                                .foregroundColor(Brand.sub)
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: 46)

                        ForEach(JourneyData.weekdayOrder, id: \.self) { wd in
                            cellView(weekday: wd, slot: slot)
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Brand.card)
            )
            .padding(.horizontal, 18)
        }
    }

    private func cellView(weekday: Int, slot: TimeSlot) -> some View {
        let items = JourneyData.stops(weekday: weekday, slot: slot)
        let doneAll = !items.isEmpty && items.allSatisfy { progress.isDone($0.stop.id) }

        return Button {
            guard !items.isEmpty else { return }
            selectedCell = TimetableCell(
                id: "\(weekday)-\(slot.rawValue)",
                titleKo: String(localized: "\(JourneyData.weekdayName(weekday)) \(slot.labelKo) (\(slot.rangeLabel))"),
                items: items
            )
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(items.isEmpty
                          ? Brand.paper
                          : (doneAll ? Brand.orange.opacity(0.20) : Brand.chip))
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(doneAll ? Brand.orange.opacity(0.45) : Color.clear,
                                  lineWidth: 1.5)

                if items.isEmpty {
                    Text(verbatim: "–")
                        .scaledFont(size: 17)
                        .foregroundColor(Brand.sub.opacity(0.35))
                } else {
                    VStack(spacing: 2) {
                        HStack(spacing: 1) {
                            ForEach(items.prefix(2), id: \.stop.id) { item in
                                Text(item.stop.emoji)
                                    .font(.system(size: items.count > 1 ? 16 : 22))
                                    .opacity(progress.isDone(item.stop.id) ? 1 : 0.55)
                            }
                        }
                        HStack(spacing: 2) {
                            ForEach(items.prefix(3), id: \.stop.id) { item in
                                Circle()
                                    .fill(progress.isDone(item.stop.id) ? Brand.orange : Brand.sub.opacity(0.35))
                                    .frame(width: 5, height: 5)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            // 색 없이도 구별: 다 배운 칸에 체크
            .overlay(alignment: .topTrailing) {
                if doneAll && differentiateWithoutColor {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(Brand.orangeText)
                        .padding(2)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(items.isEmpty)
        .accessibilityLabel(Text(verbatim: "\(JourneyData.weekdayName(weekday)) \(slot.labelKo)"))
        .accessibilityValue(items.isEmpty ? Text(verbatim: "")
                            : doneAll ? Text("완료")
                            : Text(verbatim: "\(items.filter { progress.isDone($0.stop.id) }.count)/\(items.count)"))
    }

    // MARK: 요일이 없는 코스

    private var anyDayStrip: some View {
        VStack(spacing: 0) {
            sectionHeader("airplane", "요일이 없는 코스")

            VStack(alignment: .leading, spacing: 12) {
                ForEach(JourneyData.anyDayCourses) { course in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Text(course.emoji).scaledFont(size: 17)
                            Text(course.titleKo.bidiIsolated)
                                .scaledFont(size: 17, weight: .bold)
                            Text(course.dayLabelKo)
                                .scaledFont(size: 17)
                                .foregroundColor(Brand.sub)
                            Spacer()
                            Text("\(progress.doneCount(in: course))/\(course.stopCount)")
                                .scaledFont(size: 17, weight: .bold)
                                .foregroundColor(Brand.sub)
                        }

                        HStack(spacing: 6) {
                            ForEach(course.stops) { stop in
                                Button {
                                    launcher.start(stop)
                                } label: {
                                    VStack(spacing: 3) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .fill(progress.isDone(stop.id)
                                                      ? Brand.orange.opacity(0.18)
                                                      : Brand.chip)
                                            Text(stop.emoji)
                                                .scaledFont(size: 20)
                                                .opacity(progress.isDone(stop.id) ? 1 : 0.45)
                                        }
                                        .frame(height: 52)
                                        Text(stop.time)
                                            .scaledFont(size: 17, weight: .medium)
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                            .foregroundColor(progress.isDone(stop.id) ? Brand.orangeText : Brand.sub)
                                    }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(Text(verbatim: "\(stop.time) \(stop.placeKo)"))
                                .accessibilityValue(progress.isDone(stop.id) ? Text("완료") : Text(verbatim: ""))
                            }
                        }
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Brand.card)
            )
            .padding(.horizontal, 18)
        }
    }

    private func sectionHeader(_ icon: String, _ title: LocalizedStringKey) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .scaledFont(size: 11)
                .foregroundColor(Brand.sub)
            Text(title)
                .scaledFont(size: 17, weight: .bold)
                .foregroundColor(Brand.sub)
                .accessibilityAddTraits(.isHeader)
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 20)
        .padding(.bottom, 10)
    }

    // MARK: 셀 시트

    private func cellSheet(_ cell: TimetableCell) -> some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(cell.items, id: \.stop.id) { item in
                        HStack(spacing: 12) {
                            Text(item.stop.emoji).scaledFont(size: 22)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.stop.placeKo)
                                    .scaledFont(size: 17, weight: .bold)
                                Text("\(item.course.emoji) \(item.course.titleKo.bidiIsolated) · \(item.stop.time)")
                                    .scaledFont(size: 17)
                                    .foregroundColor(Brand.sub)
                                Text(item.stop.situation)
                                    .scaledFont(size: 17)
                                    .foregroundColor(Brand.sub)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                            VStack(spacing: 6) {
                                if progress.isDone(item.stop.id) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .scaledFont(size: 16)
                                        .foregroundColor(Brand.orangeText)
                                }
                                Button {
                                    let stop = item.stop
                                    selectedCell = nil
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                        launcher.start(stop)
                                    }
                                } label: {
                                    (progress.isDone(item.stop.id) ? Text("다시") : Text("연습"))
                                        .scaledFont(size: 17, weight: .bold)
                                        .foregroundColor(Brand.onOrange)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(Brand.orange))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Brand.card)
                        )
                    }
                }
                .padding(16)
            }
            .background(Brand.paper)
            .navigationTitle(cell.titleKo)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
