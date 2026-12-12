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
    let deload: PlanDeload?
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

    /// "Back squat 235 × 6 · 5 exercises", or "5 exercises · ~45 min" with no main weight.
    private var detail: String {
        let count = day.prescriptions.count
        let exercises = count == 1 ? "1 exercise" : "\(count) exercises"
        if let main = day.prescriptions.first.map({ PlanWeek.prescription($0, deload: deload) }),
            let load = PlanText.load(main), case .load = main.target
        {
            return "\(Catalog.name(main.exerciseID)) \(load) · \(exercises)"
        }
        return "\(exercises) · ~\(PlanText.minutes(day, defaultRest: { Catalog.defaultRest($0) })) min"
    }
}
