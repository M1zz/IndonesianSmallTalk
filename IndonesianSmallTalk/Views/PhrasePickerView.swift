import SwiftUI

struct PhrasePickerView: View {
    @EnvironmentObject var store: PhraseStore
    @Environment(\.dismiss) private var dismiss
    let onPick: (MyPhrase) -> Void

    var body: some View {
        NavigationStack {
            Group {
                if store.phrases.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 40))
                            .foregroundColor(Brand.sub)
                        Text("저장된 표현이 없어요")
                            .font(.headline)
                        Text("내 표현 탭의 + 버튼으로 표현을 먼저 저장해보세요")
                            .font(.subheadline)
                            .foregroundColor(Brand.sub)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
                    List {
                        Group {
                            ForEach(store.phrases) { phrase in
                                Button(action: {
                                    onPick(phrase)
                                    dismiss()
                                }) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text(phrase.text.bidiIsolated)
                                                .scaledFont(size: 15, weight: .semibold)
                                                .foregroundColor(Brand.ink)
                                            PolarityChip(polarity: phrase.polarity)
                                        }
                                        Text(phrase.meaning.bidiIsolated)
                                            .scaledFont(size: 12)
                                            .foregroundColor(Brand.sub)
                                        if !phrase.context.isEmpty {
                                            Text(phrase.context.bidiIsolated)
                                                .scaledFont(size: 11)
                                                .foregroundColor(Brand.sub)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .listRowBackground(Brand.card)
                    }
                    .scrollContentBackground(.hidden)
                    .background(Brand.paper)
                }
            }
            .navigationTitle("내 표현에서 고르기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소", systemImage: "xmark") { dismiss() }
                }
            }
        }
    }
}
