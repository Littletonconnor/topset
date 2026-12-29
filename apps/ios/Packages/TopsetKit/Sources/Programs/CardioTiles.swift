import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The Train tab's cardio: the lifter's last two kinds as pictures, each with
/// how far or how long it went last time. A tap starts one after a 3-2-1; every other kind is behind All cardio.
struct CardioTiles: View {
    /// Changes when a workout is saved or the day turns, so the last times are read again.
    let mark: CardioTargetSection.Mark
    let onStart: (CardioActivity) -> Void
    /// Changes when a kind is chosen anywhere, so the pair follows.
    @AppStorage(CardioMemory.key) private var saved: Data?
    @State private var kinds = CardioChoices().latestTwo

    @State private var lastTimes = CardioLastTimes()
    @Environment(\.modelContext) private var context

    var body: some View {
        HStack(spacing: Space.s3) {
            ForEach(kinds) { kind in
                StartTile(kind.title, detail: lastTimes.text(for: kind), exerciseID: kind.exerciseID) { onStart(kind) }
                    .accessibilityHint("Starts after three seconds")
            }
        }
        // Both as tall as the one with more words.
        .fixedSize(horizontal: false, vertical: true)
        .task(id: mark) { lastTimes = await CardioLastTimes.load(from: context.container) }
        .onChange(of: saved, initial: true) { kinds = CardioMemory().choices.latestTwo }
    }
}

#Preview {
    CardioTiles(mark: .init(workouts: 0, newest: nil, revs: 0, today: .now)) { _ in }
        .padding()
        .background(Palette.bg)
}
