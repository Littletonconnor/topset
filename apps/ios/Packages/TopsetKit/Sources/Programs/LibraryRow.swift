import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// A program in All programs: its name and what its run came to. The one
/// running shows a small week bar.
struct LibraryRow: View {
    let program: Program
    /// Counted once when the list opens; nil until then.
    let run: ProgramRun?

    var body: some View {
        HStack(spacing: Space.s3) {
            RowIcon("list.bullet.rectangle", prominent: program.status == .active)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: program.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(1)
                Text(verbatim: Self.detail(program, run: run)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .lineLimit(1)
            }
            Spacer(minLength: Space.s2)
            if program.status == .active, let plan = program.current?.plan, let calendar = program.calendar,
                calendar.hasStarted()
            {
                WeekBar(plan: plan, current: calendar.currentWeek()).frame(width: 72)
            }
        }
    }

    /// "Week 3 of 8", "Starts Dec 14", "Sep 1 – Oct 26 · 30 of 32 workouts" or
    /// "May 4 – Jun 28 · replaced in week 5".
    static func detail(_ program: Program, run: ProgramRun?) -> String {
        guard let calendar = program.calendar else {
            let weeks = program.current?.plan.weeks ?? 1
            return weeks == 1 ? "1 week" : "\(weeks) weeks"
        }
        if program.status == .active {
            guard calendar.hasStarted() else {
                return "Starts \(calendar.firstDay.formatted(.dateTime.month(.abbreviated).day()))"
            }
            return "Week \(calendar.currentWeek()) of \(calendar.weeks)"
        }
        let end = program.endedAt ?? calendar.interval.end.addingTimeInterval(-86_400)
        let span = DateRangeText.days(from: calendar.firstDay, to: end)
        guard let run else { return span }
        if program.status == .inactive, run.weeksRun < calendar.weeks {
            return "\(span) · replaced in week \(run.weeksRun)"
        }
        return "\(span) · \(run.done) of \(run.planned) workouts"
    }
}
