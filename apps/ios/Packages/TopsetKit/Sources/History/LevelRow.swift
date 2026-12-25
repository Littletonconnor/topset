import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// "Strength level, Intermediate" on a lift with levels: a tap opens the
/// rack. Until there is a level it says what gives one. Nothing on any other lift.
struct LevelRow: View {
    let exerciseID: String

    @Environment(\.modelContext) private var context
    @Query private var athletes: [Athlete]
    @State private var own: OwnStrength?
    /// Kept, and worked out again only when something it shows changes. The first frame makes its own.
    @State private var standing: LiftStanding?
    @State private var opensRack = false

    var body: some View {
        let inputs = StandingInputs(own: own, athlete: athletes.first)
        let lift = standing ?? makeStanding(inputs)
        // A stack, so the read runs while there is no row.
        VStack(spacing: 0) {
            if !lift.bars.isEmpty {
                // Nothing is claimed while the sets are being read.
                LinkRow(
                    title: String(localized: "Strength level"), value: own == nil ? nil : StrengthText.row(lift),
                    isLast: false
                ) {
                    opensRack = true
                }
                .allowsHitTesting(own != nil)
            }
        }
        .onChange(of: inputs, initial: true) { standing = makeStanding(inputs) }
        .task(id: exerciseID) { own = await OwnStrength.load(exerciseID, from: context.container) }
        .navigationDestination(isPresented: $opensRack) {
            StrengthScreen(
                exerciseID: exerciseID,
                own: Binding {
                    own ?? OwnStrength(lift: nil, bodyweightLb: nil)
                } set: {
                    own = $0
                })
        }
    }

    private func makeStanding(_ inputs: StandingInputs) -> LiftStanding {
        LiftStanding(exerciseID, own: inputs.own?.lift, details: inputs.details, tab: .empty)
    }
}
