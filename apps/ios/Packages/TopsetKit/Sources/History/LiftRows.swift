import DesignSystem
import Store
import SwiftUI

/// Lifts in one card, each a tap from its page.
struct LiftRows: View {
    let lifts: [ExerciseStats]
    /// Where each lift is and how far it has come; nil until they are read.
    let standings: [String: LiftListRow.Standing]?

    /// About two screens of rows. A list this short is drawn whole: rows of different heights made a lazy one guess its
    /// length wrong and leave the last ones blank. A longer one stays lazy, so it opens as fast however many lifts it has.
    static let drawnWhole = 20

    var body: some View {
        Group {
            if lifts.count <= Self.drawnWhole {
                VStack(spacing: 0) { rows }
            } else {
                LazyVStack(spacing: 0) { rows }
            }
        }
        .cardSurface()
    }

    private var rows: some View {
        ForEach(Array(lifts.enumerated()), id: \.element.exerciseID) { index, stat in
            if index > 0 { Divider().overlay(Palette.separator).padding(.leading, 68) }
            NavigationLink(value: ExerciseScreen.Route(stat.exerciseID)) {
                LiftListRow(stat: stat, standing: standings?[stat.exerciseID], isRead: standings != nil)
            }
            .buttonStyle(.plain)
        }
    }
}
