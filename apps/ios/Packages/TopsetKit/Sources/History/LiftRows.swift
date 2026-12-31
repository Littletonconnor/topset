import DesignSystem
import Store
import SwiftUI

/// Lifts in one card, each a tap from its page.
struct LiftRows: View {
    let lifts: [ExerciseStats]
    /// Where each lift is and how far it has come; nil until they are read.
    let standings: [String: LiftListRow.Standing]?

    var body: some View {
        // Not lazy: rows of different heights made a lazy list guess its length wrong and leave the last ones blank.
        VStack(spacing: 0) {
            ForEach(Array(lifts.enumerated()), id: \.element.exerciseID) { index, stat in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, 68) }
                NavigationLink(value: ExerciseScreen.Route(stat.exerciseID)) {
                    LiftListRow(stat: stat, standing: standings?[stat.exerciseID], isRead: standings != nil)
                }
                .buttonStyle(.plain)
            }
        }
        .cardSurface()
    }
}
