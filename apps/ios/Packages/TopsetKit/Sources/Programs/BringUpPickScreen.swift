import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Which muscle to bring up: nine pictures, one or two picked. Next works out
/// the trade and opens it.
struct BringUpPickScreen: View {
    /// The week as it is, and the one to move sets in.
    let now: ProgramSpec
    let even: ProgramSpec
    let onStart: (BringUpTrade) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var picked: [BlockChoices.Focus] = []
    @State private var trade: BringUpTrade?
    /// The muscles picked have no room for more sets.
    @State private var isFull = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Bring up a muscle").font(.topsetLargeTitle).foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Pick one or two. They get more sets and go first for \(BringUp.weeks) weeks.")
                        .font(.topsetBody).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Space.s2)
                LazyVGrid(columns: columns, spacing: Space.s3) {
                    ForEach(BringUpTrade.choices) { muscle in
                        LiftTile(muscle.name, exerciseID: muscle.liftID, isSelected: picked.contains(muscle)) {
                            tap(muscle)
                        }
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .titleOnScroll(String(localized: "Bring up a muscle"))
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: Space.s2) {
                if isFull { Notice(.info, title: Text(verbatim: BringUpText.full(picked))) }
                PrimaryButton("Next", action: next).disabled(picked.isEmpty || isFull)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s2)
        }
        .cue(.selection, trigger: picked)
        .navigationDestination(item: $trade) { trade in
            BringUpTradeScreen(trade: trade) { onStart(trade) }
        }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Space.s3), count: typeSize.isAccessibilitySize ? 1 : 3)
    }

    /// A third muscle takes the place of the first one picked.
    private func tap(_ muscle: BlockChoices.Focus) {
        isFull = false
        picked = Self.toggled(muscle, in: picked)
    }

    static func toggled(_ muscle: BlockChoices.Focus, in picked: [BlockChoices.Focus]) -> [BlockChoices.Focus] {
        guard !picked.contains(muscle) else { return picked.filter { $0 != muscle } }
        return (picked + [muscle]).suffix(BlockChoices.maxFocus)
    }

    private func next() {
        let lifter = ReadyProgram.Input(athlete: Profile(context: context).current())
        let picked = picked
        Task {
            let made = await BringUpTrade.make(picked, now: now, even: even, for: lifter)
            guard picked == self.picked else { return }
            trade = made
            isFull = made == nil
        }
    }
}
