import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One of a friend's lifts, set out as a lift in History is: its drawing and
/// name over how far it has come, or the day they last did it, and its figure on the right. It opens
/// their page of the lift while they share their days.
struct FriendLiftRow: View {
    let lift: TrainedLiftRecord
    let friend: FriendRecord
    /// Every line is worked out once here, so drawing the row only reads it.
    private let figure: Figure?
    private let moved: Progress?
    /// The day they last did it, for a lift with nothing to count from.
    private let day: String?

    @Environment(\.dynamicTypeSize) private var typeSize

    init(lift: TrainedLiftRecord, friend: FriendRecord) {
        self.lift = lift
        self.friend = friend
        figure = Figure(lift)
        let moved = Progress(lift)
        self.moved = moved
        day = moved == nil ? lift.lastDate.map { FriendsText.when($0, starting: true) } : nil
    }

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
        return HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(lift.exerciseID)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    .lineLimit(large ? 3 : 2)
                if large, let figure { figureText(figure, alignment: .leading) }
                if let progress {
                    progress.font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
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

    /// "↑ 22 lb since October" with the gain in green, "Same since October", or the day they last did it.
    private var progress: Text? {
        guard let moved else { return day.map { Text(verbatim: $0) } }
        guard let gained = moved.gained else { return Text(verbatim: moved.words) }
        let size = Text("\(Image(systemName: "arrow.up")) \(gained)")
            .fontWeight(.semibold).foregroundStyle(Palette.statusUp)
        return Text("\(size) \(Text(verbatim: moved.words))")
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
    /// "225 lb" over "Weight", as in the lifter's own list, or "Stronger" over "In 12 weeks" from a friend
    /// whose weights are yet to show.
    struct Figure: Equatable {
        let value: String
        let caption: String
        /// They got stronger, so it shows in green.
        let isGain: Bool

        /// Nil with no weight to show and no set 12 weeks ago to count from.
        init?(_ lift: TrainedLiftRecord, unit: WeightUnit = .current) {
            if let weight = lift.weight {
                value = loadLabel(weight.loadLb, unit: unit)
                caption = String(localized: "Weight")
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

    /// How far a shared weight has come, in the words of the lifter's own list.
    struct Progress: Equatable {
        /// "22 lb", for a gain.
        let gained: String?
        /// "since October" after a gain, or the whole line.
        let words: String

        /// Nil with nothing to count from.
        init?(_ lift: TrainedLiftRecord, unit: WeightUnit = .current, now: Date = .now) {
            guard let weight = lift.weight, let was = weight.was, let date = LocalDate.date(from: was.since)
            else { return nil }
            let since = Self.since(date, wholeMonth: was.wholeMonth, now: now)
            // From the numbers as they are written, so the gain is the one the lifter would work out.
            let moved = Self.written(weight.loadLb, unit) - Self.written(was.loadLb, unit)
            let size = "\(decimalText(abs(moved))) \(unit.symbol)"
            if abs(moved) < 0.01 {
                gained = nil
                words = String(localized: "Same \(since)")
            } else if moved > 0 {
                gained = size
                words = since
            } else {
                gained = nil
                words = String(localized: "\(size) lower \(since)")
            }
        }

        private static func written(_ pounds: Double, _ unit: WeightUnit) -> Double {
            Double(loadText(pounds, unit: unit)) ?? unit.fromPounds(pounds)
        }

        /// "since October", "since Dec 7", or "since Dec 22, 2025" for a day before this year.
        private static func since(_ date: Date, wholeMonth: Bool, now: Date) -> String {
            if wholeMonth { return String(localized: "since \(date.formatted(.dateTime.month(.wide)))") }
            let day = Date.FormatStyle.dateTime.month(.abbreviated).day()
            let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
            return String(localized: "since \(date.formatted(thisYear ? day : day.year()))")
        }
    }
}
