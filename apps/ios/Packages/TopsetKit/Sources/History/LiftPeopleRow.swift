import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The lifter and every friend who trains this lift, as faces under its name.
/// A tap switches the page to that person. With no friend on the lift there is
/// no row. Drawn from the phone, with fresh workouts read behind it.
struct LiftPeopleRow: View {
    let exerciseID: String
    /// The friend shown; nil is the lifter.
    @Binding var friendID: String?

    @Environment(SyncService.self) private var sync: SyncService?
    @Query private var states: [FriendsState]
    @State private var people: [FriendRecord] = []
    @State private var colors: [String: PlateColor] = [:]

    var body: some View {
        Group {
            if people.count > 1 {
                ScrollView(.horizontal) {
                    HStack(spacing: Space.s2) { ForEach(people, content: face) }
                        .padding(.horizontal, Space.s4)
                }
                .scrollIndicators(.hidden)
                // The row runs to the screen's edges, so a longer one is seen to go on.
                .padding(.horizontal, -Space.s4)
                .cue(.selection, trigger: friendID)
            }
        }
        .onChange(of: states.first?.version, initial: true) { read() }
        .task(id: exerciseID) {
            if people.count > 1 { await sync?.refreshFriendLifts(exerciseID) }
        }
    }

    private func read() {
        let tab = states.first?.tab ?? .empty
        let all = tab.people
        let friends = tab.friends(training: exerciseID)
        people = all.filter(\.me) + friends
        colors = FriendRecord.places(all).mapValues(PlateColor.init(place:))
        // Someone who left, or stopped showing the lift, leaves the page on the lifter's own.
        if let friendID, !friends.contains(where: { $0.athleteID == friendID }) { self.friendID = nil }
    }

    private func face(_ person: FriendRecord) -> some View {
        let isOn = person.me ? friendID == nil : friendID == person.athleteID
        let name = person.me ? String(localized: "You") : person.firstName
        return Button {
            Motion.animate(.tap) { friendID = person.me ? nil : person.athleteID }
        } label: {
            HStack(spacing: Space.s2) {
                FriendFace(
                    id: person.athleteID, name: person.displayName, me: person.me, size: 36,
                    color: colors[person.athleteID])
                if isOn {
                    Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        .padding(.trailing, Space.s2)
                }
            }
            .padding(Space.s1)
            .background(isOn ? Palette.surface1 : .clear, in: .capsule)
            .overlay {
                if isOn { Capsule().strokeBorder(colors[person.athleteID]?.line ?? Palette.ink3, lineWidth: 2) }
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: name))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
