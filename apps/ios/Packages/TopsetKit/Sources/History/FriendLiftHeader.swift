import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// The picture at the top of a friend's lift, the one the lifter's own page
/// has: their level as a loaded bar, and a tap opens the rack with both on it.
/// A lift without a level keeps its drawing.
struct FriendLiftHeader: View {
    let exerciseID: String
    /// "Justin’s Back Squat".
    let title: String
    let level: LiftLevel.Level?
    /// Their workouts have been read, so a missing level is known to be missing.
    let isRead: Bool

    @Environment(\.modelContext) private var context
    @State private var own = OwnStrength(lift: nil, bodyweightLb: nil)
    @State private var opensRack = false

    var body: some View {
        let bars = StrengthBars.bars(for: exerciseID, lifter: nil)
        let detail = Catalog.exercise(exerciseID)?.detail
        // Until it is read a middle bar stands in for it, so the page keeps its place.
        let place = level.flatMap(LiftLevel.Level.allCases.firstIndex) ?? bars.count / 2
        ZStack {
            if bars.indices.contains(place), level != nil || !isRead {
                LevelCard(
                    title: title, level: level.map(StrengthText.levelName) ?? " ", detail: detail, bar: bars[place],
                    isReached: level != nil
                ) {
                    opensRack = true
                }
                .allowsHitTesting(level != nil)
            } else {
                SceneCard(
                    exerciseID, title: Text(verbatim: title), detail: detail.map { Text(verbatim: $0) }, size: .strip)
            }
        }
        .task(id: exerciseID) { own = await OwnStrength.load(exerciseID, from: context.container) }
        .navigationDestination(isPresented: $opensRack) { StrengthScreen(exerciseID: exerciseID, own: $own) }
    }
}
