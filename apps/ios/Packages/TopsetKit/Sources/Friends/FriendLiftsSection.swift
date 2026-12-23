import Contracts
import DesignSystem
import Store
import SwiftUI

/// The lifts you and a friend both log: one as a hill with your two faces on
/// it, and a row for each. Tap a row and you both walk to your levels on that
/// lift. Levels only: no weights, so it compares fairly at any size.
struct FriendLiftsSection: View {
    let lifts: [SharedLiftRecord]
    let friend: StrengthHill.Person
    let me: StrengthHill.Person

    @State private var picked: String?

    var body: some View {
        if let shown = lifts.first(where: { $0.exerciseID == picked }) ?? lifts.first {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel("Lifts you both do")
                VStack(spacing: 0) {
                    StrengthHill(exerciseID: shown.exerciseID, people: people(on: shown))
                    ForEach(Array(lifts.enumerated()), id: \.element.exerciseID) { index, lift in
                        if index > 0 { Divider().padding(.leading, 64) }
                        Button {
                            picked = lift.exerciseID
                        } label: {
                            row(lift, isShown: lift.exerciseID == shown.exerciseID)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(lift.exerciseID == shown.exerciseID ? .isSelected : [])
                    }
                }
                .cardSurface()
                .clipShape(.rect(cornerRadius: Radius.xl))
            }
            .cue(.selection, trigger: picked)
        }
    }

    private func people(on lift: SharedLiftRecord) -> [StrengthHill.Person] {
        [
            StrengthHill.Person(id: me.id, name: me.name, me: true, level: lift.mine, color: me.color),
            StrengthHill.Person(id: friend.id, name: friend.name, level: lift.theirs, color: friend.color),
        ]
    }

    private func row(_ lift: SharedLiftRecord, isShown: Bool) -> some View {
        let name = FriendsText.firstName(friend.name)
        return HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(lift.exerciseID))
                    .font(isShown ? .topsetHeadline : .topsetBody)
                    .foregroundStyle(Palette.ink)
                    .maxLines(1)
                Text(verbatim: "You: \(FriendsText.level(lift.mine)) · \(name): \(FriendsText.level(lift.theirs))")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                    .maxLines(2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 56)
        .background(isShown ? Palette.accentTint : .clear)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
