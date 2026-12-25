import Contracts
import DesignSystem
import SwiftUI

/// The lifter and every friend who trains this lift, as faces under its name.
/// A tap switches the page to that person. With no friend on the lift there is
/// no row. `ReadsLiftPeople` on the page reads who they are.
struct LiftPeopleRow: View {
    let people: LiftPeople
    /// The friend shown; nil is the lifter.
    @Binding var friendID: String?

    var body: some View {
        if people.hasFriends {
            ScrollView(.horizontal) {
                HStack(spacing: Space.s2) { ForEach(people.all, content: face) }
                    .padding(.horizontal, Space.s4)
            }
            .scrollIndicators(.hidden)
            // The row runs to the screen's edges, so a longer one is seen to go on.
            .padding(.horizontal, -Space.s4)
            .cue(.selection, trigger: friendID)
        }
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
                    color: people.colors[person.athleteID])
                if isOn {
                    Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        .padding(.trailing, Space.s2)
                }
            }
            .padding(Space.s1)
            .background(isOn ? Palette.surface1 : .clear, in: .capsule)
            .overlay {
                if isOn { Capsule().strokeBorder(people.colors[person.athleteID]?.line ?? Palette.ink3, lineWidth: 2) }
            }
            .frame(minHeight: HitTarget.min)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: name))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
