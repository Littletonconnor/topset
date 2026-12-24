import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// "Starts" and the date in the native compact date picker: tap the date and
/// the iOS calendar opens to pick any day from today. Every screen that sets
/// when a program starts uses this row.
struct StartDateRow: View {
    @Binding var date: Date
    /// What week 1 starts with on that date, under the row.
    var note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            DatePicker(
                "Starts", selection: $date, in: Calendar.current.startOfDay(for: .now)...,
                displayedComponents: .date
            )
            .datePickerStyle(.compact)
            .tint(Palette.accentText)
            if let note {
                Text(verbatim: note).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
    }

    /// What happens to the program running now: "Strength Base keeps running
    /// until then, then moves to All programs."
    static func replaced(_ running: Program, by start: Date, now: Date = .now) -> String {
        ProgramBook.keepsRunning(running, untilStartOn: start, now: now)
            ? String(localized: "\(running.name) keeps running until then, then moves to All programs.")
            : String(localized: "\(running.name) moves to All programs.")
    }

    /// "Week 1 starts with Push on Wednesday", or "Week 1 starts today with Push".
    static func note(for date: Date, days: [ProgramDay]) -> String? {
        guard let calendar = ProgramCalendar(startedOn: LocalDate.string(for: date), weeks: 1),
            let first = calendar.firstSession(in: days)
        else { return nil }
        guard let weekday = first.day.weekday else {
            return String(localized: "Week 1 starts with \(first.day.name), on any day you train.")
        }
        if Calendar.current.isDateInToday(first.date) {
            return String(localized: "Week 1 starts today with \(first.day.name).")
        }
        return String(localized: "Week 1 starts with \(first.day.name) on \(weekday.name).")
    }
}
