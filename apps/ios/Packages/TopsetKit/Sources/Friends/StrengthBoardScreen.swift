import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One lift's whole board: everyone who logs it, with level and gain, in the
/// tab's order. Opens from "See all" on a Strength card.
struct StrengthBoardScreen: View {
    let exerciseID: String

    @Query private var states: [FriendsState]

    private var rows: [StrengthRowRecord] {
        states.first?.tab.strength.first { $0.exerciseID == exerciseID }?.rows ?? []
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(rows, id: \.athleteID) { StrengthRow(row: $0) }
            }
            .padding(.vertical, Space.s2)
            .cardSurface()
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(Catalog.name(exerciseID))
        .navigationBarTitleDisplayMode(.inline)
    }
}
