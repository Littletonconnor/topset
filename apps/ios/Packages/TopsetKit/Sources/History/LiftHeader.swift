import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The picture at the top of a lift's page. On a lift with levels it is the
/// lifter's own level as a loaded bar, and a tap opens the rack. Any other
/// lift keeps its drawing, with how much stronger they got.
struct LiftHeader: View {
    let exerciseID: String
    /// "Quads · Machine · 8 workouts", until there is a gain to say.
    let subtitle: String

    @Environment(\.modelContext) private var context
    @Query private var athletes: [Athlete]
    @State private var own: OwnStrength?
    @State private var opensRack = false

    var body: some View {
        let details = LifterDetails(athletes.first, bodyweightLb: own?.bodyweightLb)
        Group {
            if LiftLevel.lifts.contains(exerciseID), !details.hasNoLevels {
                level(LiftStanding(exerciseID, own: own?.lift, details: details, tab: .empty))
            } else {
                SceneCard(
                    exerciseID, title: Text(verbatim: Catalog.name(exerciseID)),
                    detail: Text(verbatim: StrengthText.stronger(own?.lift?.gain) ?? subtitle), size: .strip)
            }
        }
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

    @ViewBuilder
    private func level(_ lift: LiftStanding) -> some View {
        // Until the level is known a middle bar stands in for it.
        let place = lift.level ?? lift.bars.count / 2
        if lift.bars.indices.contains(place) {
            // Nothing is claimed while the sets are being read: the lines hold their place.
            let words = own == nil ? .init(title: " ", detail: " ") : StrengthText.card(lift)
            LevelCard(
                title: lift.name, level: words.title, detail: words.detail, bar: lift.bars[place],
                isReached: lift.level != nil
            ) {
                opensRack = true
            }
            .allowsHitTesting(own != nil)
        }
    }
}
