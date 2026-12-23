import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The week's trail while the lifter walks or runs it: their face moves with
/// every metre, and friends stand where their week has taken them.
public struct LiveTrail: View {
    private let metres: Double
    private let covered: CGFloat

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    /// The week before this walk or run, worked out as the page opens: only the lifter moves while it is up.
    @State private var week = FriendsWeek.empty
    @State private var names: [String: String] = [:]
    @State private var me: String?

    /// - Parameters:
    ///   - metres: how far this walk or run has gone.
    ///   - covered: points at the bottom under the panel of figures.
    public init(metres: Double, covered: CGFloat) {
        self.metres = metres
        self.covered = covered
    }

    public var body: some View {
        let start = week.walkers.first { $0.id == me }?.metres ?? 0
        let mine = me.map { [TrailWalker(id: $0, metres: start + metres)] } ?? []
        TrailValley(
            walkers: week.walkers.filter { $0.id != me } + mine, me: me, light: TrailLight(at: .now), covered: covered
        ) { walker, size in
            FriendFace(
                id: walker.id, name: names[walker.id] ?? "", me: walker.id == me, size: size,
                color: week.colors[walker.id])
        }
        .onChange(of: states.first?.version, initial: true) { read() }
    }

    private func read() {
        let tab = states.first?.tab ?? .empty
        me = tab.people.first(where: \.me)?.athleteID
        week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
        names = Dictionary(tab.people.map { ($0.athleteID, $0.displayName) }) { first, _ in first }
    }
}
