import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One lift's whole board: everyone who logs it on its hill, then with level
/// and gain, in the tab's order. Opens from "See all" on a Strength card.
struct StrengthBoardScreen: View {
    let exerciseID: String

    @Query private var states: [FriendsState]

    private var rows: [StrengthRowRecord] {
        states.first?.tab.strength.first { $0.exerciseID == exerciseID }?.rows ?? []
    }

    var body: some View {
        ScrollView {
            let colors = FriendsWeek.colors(states.first?.tab.people ?? [])
            VStack(alignment: .leading, spacing: 0) {
                StrengthHill(exerciseID: exerciseID, people: FriendsStrengthSection.people(rows, colors: colors))
                    .padding(.bottom, Space.s1)
                ForEach(rows, id: \.athleteID) { StrengthRow(row: $0, color: colors[$0.athleteID]) }
            }
            .padding(.bottom, Space.s2)
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Strength")
        .navigationBarTitleDisplayMode(.inline)
    }
}
