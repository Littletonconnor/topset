import Contracts
import Foundation
import Store
import Training

// Cardio the lifter already has here, matched with what a watch or band
// recorded of it, whichever of the two arrived first.
extension HealthService {
    struct Claimed {
        /// The recordings that are nothing the lifter has here yet.
        var fresh: [RunEntry]
        /// The ones brought in earlier that still stand on their own.
        var imported: [RunSummary]
        /// How many workouts changed or left.
        var changed: Int
    }

    /// Fills the lifter's own cardio from its recordings and leaves those
    /// recordings out. One brought in before the lifter's AI logged the same
    /// class is taken out again.
    func claim(_ fresh: [RunEntry], for here: [RunSummary], log: WorkoutLog) async -> Claimed {
        let imported = here.filter { $0.source != nil }
        guard !fresh.isEmpty || !imported.isEmpty else { return Claimed(fresh: [], imported: [], changed: 0) }
        let own = here.filter { $0.source == nil }
        let recordings =
            fresh
            + imported.map { run in
                RunEntry(
                    exerciseID: run.exerciseID, startedAt: run.startedAt, metres: run.metres,
                    seconds: run.seconds ?? 0, detail: run.detail,
                    health: log.workout(run.workoutID)?.healthWorkoutID.map { (id: $0, source: run.source ?? "") })
            }
        let claims = RunMatch.claims(own: own.map(Self.recording), recordings: recordings.map(Self.recording))
        var changed = 0
        for claim in claims {
            let run = own[claim.own]
            let recording = recordings[claim.recording]
            let mine = log.workout(run.workoutID)
            let written = mine?.healthWorkoutID
            let isWhole = mine?.exercises.count == 1
            if log.absorb(recording, into: run, movesStart: claim.knowsStart) { changed += 1 }
            if claim.knowsStart, isWhole, let written {
                // The copy Topset wrote to Health has the made-up time; the recording is there with the real one.
                await WorkoutExport(store: store).remove(id: written)
            } else if claim.knowsStart, !isWhole {
                // Inside a longer workout it can't carry the recording's id, so its time is kept instead.
                SettledCardio.add(recording.startedAt, seconds: recording.seconds)
            }
            if claim.recording >= fresh.count,
                let old = log.workout(imported[claim.recording - fresh.count].workoutID)
            {
                log.discard(old)
                changed += 1
            }
        }
        if !claims.isEmpty { Diagnostics.note("cardio matched", area: "health", ["count": .int(claims.count)]) }
        let taken = Set(claims.map(\.recording))
        return Claimed(
            fresh: fresh.indices.filter { !taken.contains($0) }.map { fresh[$0] },
            imported: imported.indices.filter { !taken.contains($0 + fresh.count) }.map { imported[$0] },
            changed: changed)
    }

    static func recording(_ entry: RunEntry) -> RunRecording {
        RunRecording(
            start: entry.startedAt, metres: entry.metres, seconds: entry.seconds,
            isOnFoot: CardioExercises.isOnFoot(entry.exerciseID),
            detail: detailScore(entry.detail, metres: entry.metres), replaceable: true,
            kind: CardioKind(exerciseID: entry.exerciseID, tracking: .distanceTime),
            day: LocalDate.string(for: entry.startedAt))
    }

    static func recording(_ run: RunSummary) -> RunRecording {
        RunRecording(
            start: run.startedAt, metres: run.metres, seconds: run.seconds ?? 0, isOnFoot: run.isOnFoot,
            detail: detailScore(run.detail, metres: run.metres), replaceable: run.source != nil,
            kind: CardioKind(exerciseID: run.exerciseID, tracking: .distanceTime), day: run.localDate,
            isLoose: run.isLoose)
    }

    /// Splits plus one each for heart rate and a distance: of two recordings of one outing, the higher comes in.
    private static func detailScore(_ detail: RunDetailRecord?, metres: Double) -> Int {
        (detail?.splits.count ?? 0) + (detail?.avgBpm == nil ? 0 : 1) + (metres > 0 ? 1 : 0)
    }
}
