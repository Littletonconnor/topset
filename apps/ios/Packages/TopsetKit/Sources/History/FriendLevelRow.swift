import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A friend's level on a lift, the row the lifter's own page has. A tap opens
/// the rack with both on it.
struct FriendLevelRow: View {
    let exerciseID: String
    let level: LiftLevel.Level

    @Environment(\.modelContext) private var context
    @State private var own = OwnStrength(lift: nil, bodyweightLb: nil)
    @State private var opensRack = false

    var body: some View {
        LinkRow(
            title: String(localized: "Strength level"), value: StrengthText.levelName(level), isLast: false
        ) {
            opensRack = true
        }
        .task(id: exerciseID) { own = await OwnStrength.load(exerciseID, from: context.container) }
        .navigationDestination(isPresented: $opensRack) { StrengthScreen(exerciseID: exerciseID, own: $own) }
    }
}
