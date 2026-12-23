import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The top of a finished run or walk for a lifter with friends: their face
/// moves up the week's trail, then the gaps it changed. With no friends it
/// takes no space.
public struct TrailAfterRun: View {
    private let metres: Double

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    /// Nil until the screen is up: the trail starts as it was before this one, then moves.
    @State private var own: OwnWeek?

    /// - Parameter metres: how far this run or walk went. It is already saved.
    public init(metres: Double) {
        self.metres = metres
    }

    public var body: some View {
        if let state = states.first, state.hasFriends, state.sharing.days {
            VStack(spacing: 0) { card(state.tab) }
                .onAppear { Motion.animate(.scroll) { own = OwnWeek.read(in: context) } }
        }
    }

    @ViewBuilder
    private func card(_ tab: FriendsTabRecord) -> some View {
        let week = FriendsWeek(tab: tab, own: own ?? OwnWeek(), monday: FriendsWeek.monday())
        let gaps = own == nil ? [] : TrailGap.around(tab.people.first(where: \.me)?.athleteID, in: week, before: metres)
        if week.showsTrail {
            VStack(spacing: 0) {
                WeekTrail(week: week, people: tab.people, faceSize: 36, named: true).frame(height: 170)
                ForEach(gaps) { gap in
                    if gap.id != gaps.first?.id { Divider().padding(.leading, 68) }
                    row(gap, tab: tab, week: week)
                }
            }
            .cardSurface()
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }

    private func row(_ gap: TrailGap, tab: FriendsTabRecord, week: FriendsWeek) -> some View {
        let name = tab.people.first { $0.athleteID == gap.id }?.displayName ?? ""
        return HStack(spacing: Space.s3) {
            FriendFace(id: gap.id, name: name, color: week.colors[gap.id])
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: gap.line(FriendsText.firstName(name))).font(.topsetHeadline).foregroundStyle(Palette.ink)
                if let was = gap.wasLine {
                    Text(verbatim: was).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }
}
