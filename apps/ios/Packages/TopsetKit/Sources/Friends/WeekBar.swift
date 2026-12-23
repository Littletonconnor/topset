import DesignSystem
import SwiftUI

/// The bar everyone loads this week, with how many workouts are on it.
struct WeekBar: View {
    let week: FriendsWeek
    /// "workouts this week", where nothing else on the screen says which week.
    var named = false

    var body: some View {
        LoadedBar(plates: week.plates, planned: week.planned, leading: 104)
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "\(week.done)")
                        .numberStyle(.xl)
                        .contentTransition(.numericText(value: Double(week.done)))
                    Text("of \(week.planned)").font(.topsetHeadline)
                    Text(named ? "workouts\nthis week" : "workouts")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .minimumScaleFactor(0.7)
                }
                .motion(.number, value: week.done)
                .foregroundStyle(Palette.ink)
                .inFixedShape()
                .padding(Space.s4)
            }
    }
}
