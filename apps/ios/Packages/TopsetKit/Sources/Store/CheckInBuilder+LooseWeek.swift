import Contracts
import Foundation
import SwiftData
import Training

/// A week with no program: a calendar week, with what got better and a
/// muscle it left out.
extension CheckInBuilder {
    /// Sets another muscle has to get before one left out is worth saying.
    private static let enoughSets = 6
    /// The muscles worth a word when a week left them out, the biggest first.
    private static let bigGroups: [MuscleGroup] = [.back, .chest, .quads, .hamstrings, .shoulders]

    /// The newest calendar week ready to look back on: this one from Sunday at 6 PM, else last week.
    func looseSpan(at date: Date) -> DateInterval? {
        let calendar = Calendar.iso
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: date),
            let sunday = calendar.date(byAdding: .day, value: 6, to: thisWeek.start)
        else { return nil }
        if Self.isEvening(date, of: sunday, calendar: calendar) { return thisWeek }
        return calendar.date(byAdding: .day, value: -7, to: date)
            .flatMap { calendar.dateInterval(of: .weekOfYear, for: $0) }
    }

    /// A calendar week's own number, "202652".
    static func looseID(_ span: DateInterval) -> Int {
        let day = Calendar.iso.dateComponents([.yearForWeekOfYear, .weekOfYear], from: span.start)
        return (day.yearForWeekOfYear ?? 0) * 100 + (day.weekOfYear ?? 0)
    }

    /// A calendar week, over or not. Nil when it has nothing to show, or every workout in it was a program's.
    /// - Parameter date: when it is looked back on, for the one thing it asks; nil for a week still under way.
    func looseWeek(_ span: DateInterval, askedAt date: Date? = nil) -> WeeklyCheckIn? {
        let calendar = Calendar.iso
        let all = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: span)) } ?? []
        let lifted = all.filter(\.hasLift)
        guard lifted.contains(where: { $0.programID == nil }),
            let last = calendar.date(byAdding: .day, value: 6, to: span.start)
        else { return nil }
        let ids = Set(lifted.flatMap(\.exercises).map(\.exerciseID))
        let histories = BlockReviewer(context: context).histories(of: ids, before: span.end)
        var week = WeeklyCheckIn(
            programID: "", programName: "", week: Self.looseID(span), weeks: 0,
            firstDay: span.start, lastDay: last, daysDone: lifted.count, daysPlanned: 0, goals: [], muscles: [])
        week.gains = Self.gains(histories, from: span.start)
        week.runs = all.count { workout in
            workout.exercises.contains { ["outdoor-run", "treadmill-run"].contains($0.exerciseID) }
        }
        week.leftOut = Self.leftOut(histories, from: span.start)
        week.isLatest = true
        if let date, !defaults.bool(forKey: Self.answeredKey("", week: week.week)) {
            week.change = looseChange(after: span, at: date)
        }
        return week.gains.isEmpty && week.leftOut == nil && week.change == nil ? nil : week
    }

    /// The biggest muscle with no sets of its own in a week that worked another one hard.
    static func leftOut(_ histories: [String: [Exposure]], from first: Date) -> WeeklyCheckIn.LeftOut? {
        let start = LocalDate.string(for: first)
        var sets: [MuscleGroup: Int] = [:]
        for (id, sessions) in histories {
            let count = sessions.filter { $0.localDate >= start }.flatMap(\.sets).count(where: \.type.isWork)
            let groups = Set((Catalog.exercise(id)?.primaryMuscles ?? []).compactMap { Muscle(rawValue: $0)?.group })
            for group in groups { sets[group, default: 0] += count }
        }
        guard let missing = bigGroups.first(where: { sets[$0] == nil }),
            let most = bigGroups.filter({ sets[$0] != nil }).max(by: { (sets[$0] ?? 0) < (sets[$1] ?? 0) }),
            let count = sets[most], count >= enoughSets
        else { return nil }
        return WeeklyCheckIn.LeftOut(group: missing, trained: most, sets: count)
    }
}
