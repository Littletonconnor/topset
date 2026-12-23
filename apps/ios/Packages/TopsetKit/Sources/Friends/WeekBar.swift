import DesignSystem
import SwiftUI

/// The bar everyone loads this week, with how many workouts are on it, or how
/// many of them are the lifter's.
struct WeekBar: View {
    let week: FriendsWeek
    /// Adds "this week", where nothing else on the screen says which week.
    var named = false
    /// Counts the lifter's own workouts against their own plan, where the screen is about their training.
    var countsMine = false

    private var done: Int { countsMine ? week.mine.done : week.done }
    private var planned: Int? { countsMine ? week.minePlanned : week.planned }

    private var label: LocalizedStringKey {
        if countsMine { return "workouts\nthis week" }
        return named ? "workouts\nwith friends\nthis week" : "workouts\nwith friends"
    }

    var body: some View {
        LoadedBar(plates: week.plates, planned: week.planned, leading: 104)
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "\(done)")
                        .numberStyle(.xl)
                        .contentTransition(.numericText(value: Double(done)))
                    if let planned { Text("of \(planned)").font(.topsetHeadline) }
                    Text(label)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .minimumScaleFactor(0.7)
                }
                .motion(.number, value: done)
                .foregroundStyle(Palette.ink)
                .inFixedShape()
                .padding(Space.s4)
            }
    }
}
