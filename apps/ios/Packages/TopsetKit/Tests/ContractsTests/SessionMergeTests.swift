import Foundation
import Testing

@testable import Contracts

/// Two phones' changes to one workout, put together.
@Suite("Session merge")
struct SessionMergeTests {
    /// Two lifts: three sets of the first, two of the second.
    let base: SessionRecord

    init() throws {
        var session = try WireFormat.decoder().decode(SessionRecord.self, from: SessionRecordTests.schemaFixture())
        session.status = .inProgress
        session.endedAt = nil
        let lift = try #require(session.exercises.first)
        let set = try #require(lift.sets.last)
        session.exercises = [3, 2].enumerated().map { index, count in
            var copy = lift
            copy.id = SessionExerciseID()
            copy.exerciseId = index == 0 ? "barbell-bench-press" : "chest-supported-dumbbell-row"
            copy.position = index + 1
            copy.sets = (1...count).map { Self.logged(set, at: $0 + index * 10) }
            return copy
        }
        base = session
    }

    /// A copy of `set` with an id of its own, done `minute` minutes in.
    static func logged(_ set: LoggedSetRecord, at minute: Int, reps: Int = 8) -> LoggedSetRecord {
        var copy = set
        copy.id = SetID()
        copy.type = .working
        copy.reps = reps
        copy.position = minute
        copy.completedAt = Date(timeIntervalSince1970: 1_800_000_000 + Double(minute) * 60)
        return copy
    }

    /// `base` with a set logged on the first lift.
    func logging(at minute: Int, reps: Int) -> SessionRecord {
        var session = base
        session.exercises[0].sets.append(Self.logged(session.exercises[0].sets[0], at: minute, reps: reps))
        return session
    }

    func merge(_ mine: SessionRecord, _ theirs: SessionRecord) -> SessionRecord {
        SessionMerge(base: base, mine: mine, theirs: theirs).merged
    }

    @Test("a set logged on each phone: both are kept, in the order they were done")
    func bothSets() {
        let early = logging(at: 5, reps: 5)
        let late = logging(at: 6, reps: 6)
        for merged in [merge(early, late), merge(late, early)] {
            #expect(merged.exercises[0].sets.map(\.reps) == [8, 8, 8, 5, 6])
            #expect(merged.exercises[0].sets.map(\.position) == [1, 2, 3, 4, 5])
            #expect(merged.exercises[1].sets.count == 2)
        }
    }

    @Test("a phone that changed nothing takes the other's workout, and one alone in changing keeps its own")
    func oneSide() {
        let changed = logging(at: 5, reps: 5)
        #expect(merge(base, changed).trained == changed.trained)
        #expect(merge(changed, base).trained == changed.trained)
        #expect(merge(base, base).trained == base.trained)
    }

    @Test("corrections to different sets, and to a set's reps and its RPE, all stay")
    func corrections() {
        var mine = base
        mine.exercises[0].sets[0].reps = 7
        mine.exercises[0].sets[1].rpe = 9
        var theirs = base
        theirs.exercises[0].sets[1].loadLb = 200
        theirs.exercises[1].sets[0].reps = 12
        let merged = merge(mine, theirs)
        #expect(merged.exercises[0].sets[0].reps == 7)
        #expect(merged.exercises[0].sets[1].rpe == 9)
        #expect(merged.exercises[0].sets[1].loadLb == 200)
        #expect(merged.exercises[1].sets[0].reps == 12)
    }

    @Test("a set taken back after a save whose answer was lost goes, whether the server heard of it or not")
    func answerLost() {
        let sent = logging(at: 5, reps: 5)
        func merge(theirs: SessionRecord) -> SessionRecord {
            SessionMerge(base: theirs.heard(of: [sent], agreed: base), mine: base, theirs: theirs).merged
        }
        #expect(merge(theirs: sent).trained == base.trained)
        #expect(merge(theirs: base).trained == base.trained)
        // Still here and not on the server: it was never heard, so it isn't taken for deleted.
        let unheard = base.heard(of: [sent], agreed: base)
        #expect(SessionMerge(base: unheard, mine: sent, theirs: base).merged.trained == sent.trained)
        // Sent twice, heard once: the correction that wasn't heard is still this phone's to make.
        var corrected = sent
        corrected.exercises[0].sets[3].reps = 9
        let heard = sent.heard(of: [sent, corrected], agreed: base)
        #expect(SessionMerge(base: heard, mine: corrected, theirs: sent).merged.trained == corrected.trained)
        #expect(sent.heard(of: [corrected], agreed: sent)?.trained == sent.trained)
        // The first save of all, with nothing agreed before it.
        #expect(sent.heard(of: [sent], agreed: nil)?.trained == sent.trained)
        #expect(base.heard(of: [], agreed: nil) == nil)
    }

    @Test("the same set corrected on both phones keeps one phone's numbers whole")
    func sameSet() {
        var mine = base
        mine.exercises[0].sets[0].reps = 7
        var theirs = base
        theirs.exercises[0].sets[0].loadLb = 200
        let set = merge(mine, theirs).exercises[0].sets[0]
        #expect(set.reps == 7)
        #expect(set.loadLb == base.exercises[0].sets[0].loadLb)
    }

    @Test("a set deleted on one phone goes, unless the other changed it")
    func deleted() {
        var mine = base
        mine.exercises[0].sets.remove(at: 1)
        #expect(merge(mine, base).exercises[0].sets.count == 2)
        #expect(merge(base, mine).exercises[0].sets.count == 2)
        var theirs = base
        theirs.exercises[0].sets[1].reps = 3
        #expect(merge(mine, theirs).exercises[0].sets.map(\.reps) == [8, 3, 8])
    }

}

/// Lifts, finishing, and merges that start from nothing or are done twice.
extension SessionMergeTests {
    @Test("a lift removed on one phone keeps only the set the other logged in it since")
    func removedLift() {
        var mine = base
        mine.exercises.remove(at: 0)
        #expect(merge(mine, base).exercises.map(\.id) == [base.exercises[1].id])
        let merged = merge(mine, logging(at: 5, reps: 5))
        #expect(merged.exercises.count == 2)
        #expect(merged.exercises[0].sets.map(\.reps) == [5])
    }

    @Test("a lift added on each phone: both are kept")
    func addedLifts() {
        var mine = base
        var theirs = base
        var lift = base.exercises[1]
        lift.id = SessionExerciseID()
        lift.sets = [Self.logged(lift.sets[0], at: 30)]
        mine.exercises.append(lift)
        lift.id = SessionExerciseID()
        lift.sets = [Self.logged(lift.sets[0], at: 20)]
        theirs.exercises.append(lift)
        let merged = merge(mine, theirs)
        #expect(merged.exercises.map(\.position) == [1, 2, 3, 4])
        #expect(merged.exercises[2].id == theirs.exercises[2].id)
        #expect(merged.exercises[3].id == mine.exercises[2].id)
    }

    @Test("lifts moved on one phone stay moved, whichever phone puts the two together")
    func order() {
        var moved = base
        moved.exercises.reverse()
        #expect(merge(moved, base).exercises.map(\.id) == moved.exercises.map(\.id))
        #expect(merge(base, moved).exercises.map(\.id) == moved.exercises.map(\.id))
    }

    @Test("a workout finished on one phone is finished with the other's last set in it")
    func finished() {
        let end = Date(timeIntervalSince1970: 1_800_003_600)
        var done = base
        done.status = .completed
        done.endedAt = end
        let going = logging(at: 5, reps: 5)
        for merged in [merge(done, going), merge(going, done)] {
            #expect(merged.status == .completed)
            #expect(merged.endedAt == end)
            #expect(merged.exercises[0].sets.count == 4)
        }
        var later = done
        later.endedAt = end.addingTimeInterval(60)
        #expect(merge(done, later).endedAt == later.endedAt)
        #expect(merge(later, done).endedAt == later.endedAt)
    }

    @Test("with no copy both started from, every set and note is kept")
    func noBase() {
        var mine = base
        mine.exercises[0].sets.remove(at: 0)
        mine.note = nil
        var theirs = base
        theirs.exercises[0].sets.remove(at: 2)
        theirs.note = "Left shoulder"
        let merged = SessionMerge(base: nil, mine: mine, theirs: theirs).merged
        #expect(Set(merged.exercises[0].sets.map(\.id)) == Set(base.exercises[0].sets.map(\.id)))
        #expect(merged.exercises[0].sets.count == 3)
        #expect(merged.note == "Left shoulder")
    }

    @Test("a set id is never in the workout twice, which the server would refuse")
    func setOnce() {
        var theirs = base
        theirs.exercises[1].sets.append(theirs.exercises[0].sets.removeLast())
        var mine = base
        mine.exercises[0].sets[2].reps = 4
        let ids = merge(mine, theirs).exercises.flatMap(\.sets).map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test("the merge sent back and merged again changes nothing more")
    func settles() {
        let merged = merge(logging(at: 5, reps: 5), logging(at: 6, reps: 6))
        let theirs = SessionMerge(base: logging(at: 6, reps: 6), mine: logging(at: 6, reps: 6), theirs: merged).merged
        #expect(theirs.exercises.map(\.id) == merged.exercises.map(\.id))
        let again = SessionMerge(base: merged, mine: merged, theirs: merged).merged
        #expect(again.trained == merged.trained)
    }
}
