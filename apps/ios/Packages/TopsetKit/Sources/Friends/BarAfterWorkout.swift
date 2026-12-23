import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// On Workout complete, for a lifter with friends: the week's bar as it was,
/// then their plate slides on. The big number is the lifter's own workouts, as
/// the rest of that screen counts, and everyone's total is the line under it.
/// With no friends, or a plan already full, it takes no space.
public struct BarAfterWorkout: View {
    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    /// Nil until the screen is up: the bar starts without this workout.
    @State private var own: OwnWeek?

    public init() {}

    public var body: some View {
        if let state = states.first, state.hasFriends, state.sharing.days {
            let week = FriendsWeek(tab: state.tab, own: own ?? OwnWeek(), monday: FriendsWeek.monday())
            VStack(spacing: 0) {
                if week.showsBar { card(week) }
            }
            .onAppear { own = OwnWeek.read(in: context) }
        }
    }

    private func card(_ week: FriendsWeek) -> some View {
        VStack(spacing: 0) {
            WeekBar(week: week, countsMine: true).frame(height: 160)
            Text("\(week.done) of \(week.planned) with friends")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .contentTransition(.numericText(value: Double(week.done)))
                .motion(.number, value: week.done)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding([.horizontal, .bottom], Space.s4)
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: week.spokenAfterWorkout))
    }
}
