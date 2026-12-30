//
//  PhraseWidget.swift
//
//  홈 · 잠금 화면: 배우는 말로 오늘의 한마디. 듣기 단추를 누르면 앱을 열지 않고 읽어 준다. 무료.
//  앱이 앱 그룹에 적어 둔 PhraseOfDay 만 읽는다.
//

import AppIntents
import SwiftUI
import WidgetKit

struct PhraseEntry: TimelineEntry {
    let date: Date
    let phrase: PhraseOfDay?
}

struct PhraseProvider: TimelineProvider {
    private func today() -> PhraseEntry {
        PhraseEntry(date: .now, phrase: PhraseOfDay.load().last { $0.day <= .now })
    }

    func placeholder(in context: Context) -> PhraseEntry { today() }

    func getSnapshot(in context: Context, completion: @escaping (PhraseEntry) -> Void) { completion(today()) }

    /// 자정마다 다음 문장으로. 앱을 14일 넘게 안 열면 마지막 문장이 남는다.
    func getTimeline(in context: Context, completion: @escaping (Timeline<PhraseEntry>) -> Void) {
        let next = PhraseOfDay.load().filter { $0.day > .now }.map { PhraseEntry(date: $0.day, phrase: $0) }
        completion(Timeline(entries: [today()] + next, policy: .never))
    }
}

struct PhraseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let phrase: PhraseOfDay?

    /// 앱의 AccentColor 와 같은 남색.
    private var tint: Color {
        scheme == .dark ? Color(red: 0.659, green: 0.706, blue: 1) : Color(red: 0.231, green: 0.298, blue: 0.792)
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .containerBackground(.background, for: .widget)
            .widgetURL(PhraseOfDay.url)
    }

    /// 글자를 줄이지 않는다. 다 들어가지 않으면 뜻부터 빼고, 그래도 길면 문장 끝을 줄임표로 맺는다.
    @ViewBuilder private var content: some View {
        if let phrase {
            if family == .accessoryRectangular {
                ViewThatFits(in: .vertical) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(phrase.text).font(.headline).fixedSize(horizontal: false, vertical: true).widgetAccentable()
                        Text(phrase.meaning).font(.body).lineLimit(1)
                    }
                    Text(phrase.text).font(.headline).widgetAccentable()
                }
                .dynamicTypeSize(.large)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ViewThatFits(in: .vertical) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(phrase.text).font(.headline).fixedSize(horizontal: false, vertical: true)
                            Text(phrase.meaning).font(.body).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        Text(phrase.text).font(.headline).fixedSize(horizontal: false, vertical: true)
                        Text(phrase.text).font(.headline)
                    }
                    .frame(maxHeight: .infinity, alignment: .topLeading)
                    Button(intent: SpeakPhraseIntent(phrase)) {
                        Label("듣기", systemImage: "speaker.wave.2.fill")
                            .font(.body.weight(.semibold))
                            .lineLimit(1)
                            .frame(maxWidth: family == .systemSmall ? .infinity : nil)
                    }
                    .tint(tint)
                }
                .dynamicTypeSize(.large)
            }
        } else {
            Text("오늘의 한마디").font(.body).foregroundStyle(.secondary)
        }
    }
}

@main
struct PhraseWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PhraseWidget", provider: PhraseProvider()) { entry in
            PhraseWidgetView(phrase: entry.phrase)
        }
        .configurationDisplayName("오늘의 한마디")
        .description("배우는 말 한 문장을 날마다 보여 주고 소리로 들려줘요.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
