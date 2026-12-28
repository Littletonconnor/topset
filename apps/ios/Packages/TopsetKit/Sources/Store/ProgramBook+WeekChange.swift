import Contracts
import Foundation
import SwiftData
import Training

/// Answering a week's one question. Each answer writes to the phone at once and closes the week, so the next
/// question waits for the next one.
extension ProgramBook {
    /// Makes the change. Nil when the program has changed since and it no longer fits. A weight goal is picked on
    /// a page of its own, so a yes only leaves the week.
    public func take(
        _ change: WeekChange, from review: WeeklyCheckIn, defaults: UserDefaults = .standard, at date: Date = .now
    ) -> WeekChange.Taken? {
        let version = findProgram(review.programID)?.current?.number
        switch change {
        case .maxes(let steps):
            guard take(steps, at: date) else { return outdated(change) }
        case .lighter(let offer):
            let written = Set(takeDeload(offer, at: date).map(\.id))
            guard offer.week == nil || !written.isEmpty else { return outdated(change) }
            let entries = Diagnostics.attempt { try context.fetch(ProgramQuery.changes()) } ?? []
            return close(
                change, from: review, undoneBy: entries.filter { $0.overrideID.map(written.contains) ?? false },
                defaults: defaults, at: date)
        case .evenSets(let end):
            guard let program = findProgram(end.run.programID),
                BringUpRun.current(for: program, defaults: defaults) == end.run
            else { return outdated(change) }
            backToEven(end.run, in: program, defaults: defaults, at: date)
        case .ownSets(let find):
            guard goBack(to: find, defaults: defaults, at: date) else { return outdated(change) }
        case .weight:
            WeightAsk.markOffered(defaults: defaults)
            return close(change, from: review, undoneBy: [], defaults: defaults, at: date)
        }
        return taken(change, from: review, since: version, defaults: defaults, at: date)
    }

    /// What was done about it on its own page: the program has moved on from the version it had. Nil when it hasn't.
    public func taken(
        _ change: WeekChange, from review: WeeklyCheckIn, since version: Int?, defaults: UserDefaults = .standard,
        at date: Date = .now
    ) -> WeekChange.Taken? {
        guard let program = findProgram(review.programID), let current = program.current, current.number != version
        else { return nil }
        var taken = close(
            change, from: review, undoneBy: [entry(creating: current, of: program)].compactMap(\.self),
            defaults: defaults, at: date)
        // Even sets again, or another muscle in its place.
        if case .evenSets = change, let next = BringUpRun.current(for: program, defaults: defaults) {
            taken.text = BringUpText.title(next.muscles)
        }
        return taken
    }

    /// Not now, or answered on its own page: the week asks nothing more.
    public func turnDown(
        _ change: WeekChange, from review: WeeklyCheckIn, defaults: UserDefaults = .standard, at date: Date = .now
    ) {
        switch change {
        case .lighter(let offer): WorkoutLog(context: context).answer(offer, at: date)
        case .weight: WeightAsk.markOffered(defaults: defaults)
        // These say no on their own pages. Six weeks of extra sets ask again after another week.
        case .maxes, .ownSets, .evenSets: break
        }
        answered(review, defaults: defaults, at: date)
        Diagnostics.note("week change turned down", area: "coach", ["kind": .name(change.kind)])
    }

    /// Puts back what a yes changed, and the question with it.
    public func undo(
        _ taken: WeekChange.Taken, from review: WeeklyCheckIn, defaults: UserDefaults = .standard, at date: Date = .now
    ) {
        if case .ownSets = taken.change, let program = findProgram(review.programID),
            let own = ownSetsTaken(in: program, defaults: defaults, at: date)
        {
            // Undone is an answer, so the week asks nothing else.
            undo(own, defaults: defaults, at: date)
            return
        }
        let ids = Set(taken.entryIDs)
        for entry in (Diagnostics.attempt { try context.fetch(ProgramQuery.changes()) } ?? [])
        where ids.contains(entry.id) {
            undo(entry, at: date)
        }
        switch taken.change {
        case .lighter(let offer):
            for id in offer.exerciseIDs { ExerciseStatsQuery.stats(for: id, in: context)?.stallAnsweredAt = nil }
            save()
        case .evenSets(let end): end.run.save(defaults)
        case .maxes, .ownSets, .weight: break
        }
        CheckInBuilder.setAnswered(false, on: review, defaults: defaults)
        Diagnostics.note("week change undone", area: "coach", ["kind": .name(taken.change.kind)])
    }

    private func close(
        _ change: WeekChange, from review: WeeklyCheckIn, undoneBy entries: [ChangeEntry], defaults: UserDefaults,
        at date: Date
    ) -> WeekChange.Taken {
        answered(review, defaults: defaults, at: date)
        Diagnostics.note("week change taken", area: "coach", ["kind": .name(change.kind)])
        return WeekChange.Taken(change: change, text: WeekChangeText.done(change), entryIDs: entries.map(\.id))
    }

    private func outdated(_ change: WeekChange) -> WeekChange.Taken? {
        Diagnostics.note("week change no longer fits", area: "coach", ["kind": .name(change.kind)])
        return nil
    }
}
