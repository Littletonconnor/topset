import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// On Workout complete, for a lifter with friends: the week's bar as it was,
/// then their plate slides on. With no friends, or a plan already full, it
/// takes no space.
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
                if week.showsBar {
                    WeekBar(week: week, named: true)
                        .frame(height: 160)
                        .cardSurface()
                        .clipShape(.rect(cornerRadius: Radius.xl))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(
                            Text("Your plate is on. \(week.done) of \(week.planned) workouts this week with friends."))
                }
            }
            .onAppear { own = OwnWeek.read(in: context) }
        }
    }
}
