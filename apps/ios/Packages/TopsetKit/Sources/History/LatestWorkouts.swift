import DesignSystem
import SwiftUI

/// The last few workouts of a lift on its page, and the way to all of them.
struct LatestWorkouts: View {
    let rows: [SessionRows.Row]
    let onAll: () -> Void

    private static let shown = 3

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text("Latest").font(.topsetTitle3).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            SessionRows(
                rows: Array(rows.prefix(Self.shown)),
                more: rows.count > Self.shown ? SessionNoun.workout.all(rows.count) : nil, onMore: onAll)
        }
    }
}
