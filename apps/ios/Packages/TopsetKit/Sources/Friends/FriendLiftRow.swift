import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// One of a friend's lifts, set out as a lift in History is: its drawing and
/// name with the day they last did it, and its figure on the right. It opens
/// their page of the lift while they share their days.
struct FriendLiftRow: View {
    let lift: TrainedLiftRecord
    let friend: FriendRecord

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if friend.lifts.contains(lift.exerciseID) {
            NavigationLink(value: FriendLiftRoute(exerciseID: lift.exerciseID, friendID: friend.athleteID)) {
                row(opens: true)
            }
            .buttonStyle(.plain)
        } else {
            row(opens: false)
        }
    }

    private func row(opens: Bool) -> some View {
        let large = typeSize.isAccessibilitySize
        let figure = Figure(lift)
        return HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    .lineLimit(large ? 3 : 2)
                if large, let figure { figureText(figure, alignment: .leading) }
                if let day = lift.lastDate {
                    Text(verbatim: FriendsText.when(day, starting: true))
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            Spacer(minLength: Space.s2)
            if !large, let figure { figureText(figure, alignment: .trailing).fixedSize() }
            if opens { Chevron() }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func figureText(_ figure: Figure, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(verbatim: figure.value).font(.topsetHeadline).monospacedDigit()
                .foregroundStyle(figure.isGain ? Palette.statusUp : Palette.ink)
            Text(verbatim: figure.caption).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }
}

extension FriendLiftRow {
    /// "244 lb" over "Est. max", or "Stronger" over "In 12 weeks" from a friend who keeps weights private.
    struct Figure: Equatable {
        let value: String
        let caption: String
        /// They got stronger, so it shows in green.
        let isGain: Bool

        /// Nil with no weight to show and no set 12 weeks ago to count from.
        init?(_ lift: TrainedLiftRecord, unit: WeightUnit = .current) {
            if let e1rm = lift.e1rmLb {
                value = loadLabel(e1rm, unit: unit, whole: true)
                caption = String(localized: "Est. max")
                isGain = false
            } else if let gain = lift.gainPct {
                // To a tenth, so a change too small to see reads as the same.
                let moved = (gain * 10).rounded()
                value =
                    moved == 0
                    ? String(localized: "Same")
                    : moved > 0 ? String(localized: "Stronger") : String(localized: "Lower")
                caption = String(localized: "In 12 weeks")
                isGain = moved > 0
            } else {
                return nil
            }
        }
    }
}
