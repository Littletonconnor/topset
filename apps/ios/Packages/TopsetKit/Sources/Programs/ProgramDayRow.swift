import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// A day of the selected week: its first lift, its date, name, what it holds, and whether
/// it is done, today, or still to come. A day done says the top set it came to, and one gone
/// by that wasn't says so, never the plan as if it were still ahead. Opens the day.
struct ProgramDayRow: View {
    let day: ProgramDay
    let date: Date?
    /// The date it was planned on, when this week moved it.
    var movedFrom: Date?
    /// On any days, the day's place in the week, in place of the date.
    var place: Int?
    /// "Next up", in a program that stopped before it: its date is long gone.
    var order: String?
    let done: Bool
    /// "Back Squat 255 × 6", once done.
    var result: String?
    /// Its date has gone by and it wasn't trained.
    var missed = false
    /// The day as the selected week runs it: deload and that week's changes.
    let thisWeek: DayWeek
    let onOpen: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    /// The first lift, as large as three lines of words.
    static let drawing: CGFloat = 64

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Space.s3) {
                ExerciseIcon(thisWeek.running.first?.shown.exerciseID ?? "other", size: Self.drawing)
                VStack(alignment: .leading, spacing: 2) {
                    if let when {
                        Text(verbatim: when).font(.topsetFootnote.weight(isToday ? .semibold : .regular))
                            .foregroundStyle(isToday ? Palette.ink : Palette.ink2)
                    }
                    Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(2)
                        .multilineTextAlignment(.leading)
                    detailText.font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                trailing
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .frame(minHeight: 64)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityValue(Text(verbatim: done ? "Done" : ""))
    }

    /// The whole line, or the main lift alone where the line would be cut short. A day done takes a second line
    /// for a long lift's set.
    @ViewBuilder
    private var detailText: some View {
        if let brief, !typeSize.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                Text(verbatim: detail).maxLines(1)
                Text(verbatim: brief).maxLines(1)
            }
        } else if done, result != nil {
            ViewThatFits(in: .horizontal) {
                Text(verbatim: detail)
                Text(verbatim: Self.setBelow(detail))
            }
        } else {
            Text(verbatim: detail).maxLines(1)
        }
    }

    @ViewBuilder
    private var trailing: some View {
        if done {
            DoneCheck()
        } else {
            Chevron()
        }
    }

    /// "Today", "Monday, Dec 14", or "Day 2" on any days.
    private var when: String? {
        if let order { return order }
        if isToday { return String(localized: "Today") }
        if let date { return date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()) }
        return place.map { String(localized: "Day \($0)") }
    }

    /// Its date is today, and that is what the row says: one a stopped program never got to isn't due.
    var isToday: Bool {
        order == nil && date.map { Calendar.current.isDateInToday($0) } == true
    }

    /// The day's top set once done, "Not trained" once missed; still to come,
    /// "Back squat 235 × 6 · 5 exercises", or "5 exercises · ~45 min" with no
    /// main weight; "Rest day this week" or "Changed this week" first when
    /// the week changed it.
    var detail: String {
        if done, let result { return result }
        if let movedFrom { return String(localized: "Moved from \(movedFrom.formatted(.dateTime.weekday(.wide)))") }
        if let whole = thisWeek.whole { return DayScreen.wholeText(whole) }
        if missed, !done { return String(localized: "Not trained") }
        let running = thisWeek.running
        let count = running.count
        let exercises = count == 1 ? "1 exercise" : "\(count) exercises"
        let changed = thisWeek.isAsPlanned ? "" : String(localized: "Changed this week · ")
        // The next load is next time's: a done day leaves it out.
        if !done, let mainLift { return changed + "\(mainLift) · \(exercises)" }
        var lasting = day
        lasting.prescriptions = running.map(\.shown)
        return changed + "\(exercises) · ~\(PlanText.minutes(lasting)) min"
    }

    /// "Barbell Bench Press" with "195 × 8 @ 7" on a line under it.
    static func setBelow(_ result: String) -> String {
        guard let gap = result.range(of: #" (?=\S+ × )"#, options: .regularExpression) else { return result }
        return result.replacingCharacters(in: gap, with: "\n")
    }

    /// "Back squat 235 × 6", for a day still to come whose first lift has a weight.
    private var mainLift: String? {
        guard let main = thisWeek.running.first?.shown, let load = PlanText.heaviest(main), case .load = main.target
        else { return nil }
        return "\(Catalog.name(main.exerciseID)) \(load)"
    }

    /// What `detail` opens with, for a phone too narrow for its count of exercises; nil when it names no lift.
    var brief: String? {
        guard let mainLift, detail.contains(mainLift) else { return nil }
        return detail.hasPrefix(mainLift) ? mainLift : String(localized: "Changed this week")
    }
}
