import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// A day of the selected week: its date, name, what it holds, and whether
/// it is done, today, or still to come. Opens the day.
struct ProgramDayRow: View {
    let day: ProgramDay
    let date: Date?
    let done: Bool
    /// The day as the selected week runs it: deload and that week's changes.
    let thisWeek: DayWeek
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: Space.s3) {
                if let date {
                    DateTile(date: date, highlighted: isToday)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: day.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(1)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(1)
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
        .accessibilityValue(Text(verbatim: done ? "Done" : isToday ? "Today" : ""))
    }

    @ViewBuilder
    private var trailing: some View {
        if done {
            Image(systemName: "checkmark")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Palette.onAccent)
                .frame(width: 28, height: 28)
                .background(Palette.accent, in: .circle)
                .accessibilityHidden(true)
        } else if isToday {
            Badge(verbatim: String(localized: "Today"), prominent: true)
        } else {
            Chevron()
        }
    }

    private var isToday: Bool {
        date.map { Calendar.current.isDateInToday($0) } ?? false
    }

    /// "Back squat 235 × 6 · 5 exercises", or "5 exercises · ~45 min" with no
    /// main weight; "Rest day this week" or "Changed this week" first when
    /// the week changed it.
    private var detail: String {
        if let whole = thisWeek.whole { return DayScreen.wholeText(whole) }
        let running = thisWeek.running
        let count = running.count
        let exercises = count == 1 ? "1 exercise" : "\(count) exercises"
        let changed = thisWeek.isAsPlanned ? "" : String(localized: "Changed this week · ")
        if let main = running.first?.shown, let load = PlanText.load(main), case .load = main.target {
            return changed + "\(Catalog.name(main.exerciseID)) \(load) · \(exercises)"
        }
        return changed + "\(exercises) · ~\(PlanText.minutes(day, defaultRest: { Catalog.defaultRest($0) })) min"
    }
}
