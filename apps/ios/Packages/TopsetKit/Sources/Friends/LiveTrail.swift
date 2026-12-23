import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The week's trail while the lifter walks or runs it: their face moves with
/// every metre, friends stand where their week has taken them, and cheers
/// waiting for this one fly from a flag at the first mile.
public struct LiveTrail: View {
    private let metres: Double
    private let covered: CGFloat

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @Query private var finished: [Workout]
    /// The week before this walk or run.
    @State private var own = OwnWeek()

    /// - Parameters:
    ///   - metres: how far this walk or run has gone.
    ///   - covered: points at the bottom under the panel of figures.
    public init(metres: Double, covered: CGFloat) {
        self.metres = metres
        self.covered = covered
        var last = WorkoutQuery.completed()
        last.fetchLimit = 1
        _finished = Query(last)
    }

    public var body: some View {
        let tab = states.first?.tab ?? .empty
        let me = tab.people.first(where: \.me)?.athleteID
        let week = FriendsWeek(
            tab: tab, own: OwnWeek(days: own.days, metres: own.metres + metres), monday: FriendsWeek.monday())
        let names = Dictionary(tab.people.map { ($0.athleteID, $0.displayName) }) { first, _ in first }
        TrailValley(
            walkers: week.walkers, me: me, light: TrailLight(at: .now), covered: covered,
            flag: flag(week, tab: tab, me: me)
        ) { walker, size in
            FriendFace(
                id: walker.id, name: names[walker.id] ?? "", me: walker.id == me, size: size,
                color: week.colors[walker.id])
        }
        .onAppear { own = OwnWeek.read(in: context) }
    }

    /// The first friend who cheered, at the first mile of this one, until it is passed.
    private func flag(_ week: FriendsWeek, tab: FriendsTabRecord, me: String?) -> TrailWalker? {
        guard metres < CheerWaiting.flagAt,
            let cheerer = CheerWaiting(tab, last: finished.first?.id)?.faces.first
        else { return nil }
        let mine = week.walkers.first { $0.id == me }?.metres ?? metres
        return TrailWalker(id: cheerer.athleteID, metres: mine - metres + CheerWaiting.flagAt)
    }
}
