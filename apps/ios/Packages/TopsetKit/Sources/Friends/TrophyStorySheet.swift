import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One of your trophies, opened from your case: how many times and when
/// first, then each time it was won; a row opens that result's page. A friend's
/// case shows only the trophy and its count.
struct TrophyStorySheet: View {
    let sync: SyncService
    @Environment(\.dismiss) private var dismiss
    @State private var story: TrophyStoryText
    @State private var revealing: ChallengeResultRoute?
    /// The trophy bounces once as the sheet opens.
    @State private var bounced = false
    private let kind: TrophyKind

    init(kind: TrophyKind, count: Int, past: [ChallengeResultRecord], sync: SyncService) {
        self.kind = kind
        self.sync = sync
        _story = State(initialValue: TrophyStoryText(kind: kind, count: count, past: past))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: Space.s2) {
                        Image(systemName: ChallengeText.trophySymbol(kind))
                            .font(.topsetSymbolEmpty.weight(.semibold))
                            .foregroundStyle(Palette.ink)
                            .frame(width: 76, height: 76)
                            .background(Palette.track, in: .circle)
                            .symbolEffect(.bounce, value: bounced)
                            .accessibilityHidden(true)
                        Text(verbatim: story.title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                        Text(verbatim: story.line).font(.topsetBody).foregroundStyle(Palette.ink2)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
                if !story.wins.isEmpty {
                    Section {
                        ForEach(story.wins) { win in
                            Button {
                                revealing = ChallengeResultRoute(id: win.id)
                            } label: {
                                row(win)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .sheet(item: $revealing) { route in ChallengeResultLookup(resultID: route.id, sync: sync) }
        }
        .presentationDetents([.medium, .large])
        .onAppear { bounced = true }
    }

    private func row(_ win: TrophyStoryText.Win) -> some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: win.what).font(.topsetBody).foregroundStyle(Palette.ink)
                Text(verbatim: "\(win.day) · \(win.score)")
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            Image(systemName: "chevron.right")
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink3)
        }
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
