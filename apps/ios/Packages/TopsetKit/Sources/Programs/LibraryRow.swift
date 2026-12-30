import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// A program in All programs: its weeks as plates on a bar, its name, and what
/// its run came to or the week it is in.
struct LibraryRow: View {
    let program: Program
    /// Counted once when the list opens; nil until then.
    let run: ProgramRun?
    /// The days each week had done; nil until they are read, just after the list opens.
    let doneByWeek: [Int]?

    var body: some View {
        HStack(spacing: Space.s3) {
            LibraryRack(
                done: doneByWeek ?? Array(repeating: 0, count: program.current?.plan.weeks ?? 1),
                planned: program.current?.plan.days.count ?? 0)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: program.name).font(.topsetHeadline).foregroundStyle(Palette.ink).maxLines(2)
                DottedText(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .maxLines(2)
            }
            Spacer(minLength: 0)
        }
    }

    /// The detail, after the phase's name for a program of several.
    private var line: String {
        let detail = Self.detail(program, run: run, doneByWeek: doneByWeek)
        return program.phase.map { "\($0.name) · \(detail)" } ?? detail
    }

    /// "Week 3 of 8", "Starts Dec 14", "Sep 1 – Oct 26 · 30 of 32 workouts" or
    /// "May 4 – Jun 28 · stopped in week 5".
    static func detail(_ program: Program, run: ProgramRun?, doneByWeek: [Int]? = nil) -> String {
        guard let calendar = program.calendar else {
            let weeks = program.current?.plan.weeks ?? 1
            return weeks == 1 ? "1 week" : "\(weeks) weeks"
        }
        if program.isInUse {
            guard calendar.hasStarted() else {
                return "Starts \(calendar.firstDay.formatted(.dateTime.month(.abbreviated).day()))"
            }
            return calendar.weekText(calendar.currentWeek())
        }
        let end = program.endedAt ?? calendar.interval.end.addingTimeInterval(-86_400)
        let span = DateRangeText.days(from: calendar.firstDay, to: end)
        guard let run else { return span }
        if program.status == .inactive, run.weeksRun < calendar.weeks {
            return "\(span) · stopped in week \(run.weeksRun)"
        }
        return "\(span) · \(run.done(byWeek: doneByWeek)) of \(run.planned) workouts"
    }
}
