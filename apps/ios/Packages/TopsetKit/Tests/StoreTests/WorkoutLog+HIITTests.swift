import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Workout log: HIIT")
struct WorkoutLogHIITTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private static let squat = HIITMove(
        exerciseID: "goblet-squat", name: "Goblet Squat", loadLb: 35, amount: .seconds(40), note: "Elbows in")
    private static let pushUp = HIITMove(exerciseID: "push-up", name: "Push-Up", amount: .reps(15))
    private static let plank = HIITMove(exerciseID: "plank", name: "Plank", amount: .seconds(30))

    private func started(_ moves: [HIITMove] = [squat, pushUp, plank], rounds: Int = 3) throws -> Workout {
        try #require(log.start(HIITPlan(moves: moves, rounds: rounds)))
    }

    /// Does every set as planned.
    private func doAll(_ workout: Workout) {
        for lift in workout.orderedExercises {
            for set in lift.orderedSets { log.log(set, via: .row, restSeconds: 0) }
        }
    }

    @Test("Start makes an ordinary workout: a set of each move for every round, with its weight, time and note")
    func start() throws {
        let workout = try started()
        let lifts = workout.orderedExercises
        #expect(workout.isHIIT)
        #expect(lifts.map(\.exerciseID) == ["goblet-squat", "push-up", "plank"])
        #expect(lifts.map(\.sets.count) == [3, 3, 3])
        #expect(Set(lifts.map(\.superset)) == ["A"])
        #expect(lifts.map(\.circuitRestSeconds) == [15, 15, 15] && lifts.map(\.supersetRestSeconds) == [60, 60, 60])
        let squat = try #require(lifts.first)
        #expect(squat.tracking == .weightTime && squat.loadMode == .weight && squat.note == "Elbows in")
        #expect(squat.orderedSets.allSatisfy { $0.loadLb == 35 && $0.durationS == 40 && $0.reps == nil })
        #expect(lifts[1].tracking == .reps && lifts[1].loadMode == .repsOnly)
        #expect(lifts[1].orderedSets.allSatisfy { $0.reps == 15 && $0.durationS == nil })
        #expect(lifts[2].tracking == .time)
    }

    @Test("nothing starts with no moves, or over a workout already running")
    func refuses() throws {
        #expect(log.start(HIITPlan()) == nil)
        _ = try started()
        #expect(log.start(HIITPlan(moves: [Self.plank])) == nil)
    }

    @Test("a weighted squat may be done with no weight, and one move alone has no letter")
    func alone() throws {
        let workout = try started([HIITMove(exerciseID: "goblet-squat", name: "Goblet Squat")])
        let lift = try #require(workout.orderedExercises.first)
        #expect(lift.superset == nil && lift.isCircuit && lift.loadMode == .repsOnly)
        log.tidySupersets(workout.orderedExercises)
        #expect(lift.isCircuit)
    }

    @Test("a move added halfway joins the rounds still to do")
    func add() throws {
        let workout = try started([Self.squat, Self.pushUp])
        for lift in workout.orderedExercises {
            log.log(try #require(lift.orderedSets.first), via: .row, restSeconds: 0)
        }
        let added = log.add(Self.plank, to: workout)
        #expect(added.sets.count == 2 && added.superset == "A" && added.circuitRestSeconds == 15)
        #expect(workout.orderedExercises.last?.id == added.id)
    }

    @Test("a move added to a single one makes rounds of two")
    func addToOne() throws {
        let workout = try started([Self.squat])
        log.add(Self.plank, to: workout)
        #expect(workout.orderedExercises.map(\.superset) == ["A", "A"])
    }

    @Test("the next one offers the moves just done, once each, with their weight, time and note")
    func recent() throws {
        #expect(RecentHIIT.moves(in: container.mainContext).isEmpty)
        let workout = try started()
        doAll(workout)
        _ = log.finish(workout)
        let moves = RecentHIIT.moves(in: container.mainContext)
        #expect(moves.map(\.name) == ["Goblet Squat", "Push-Up", "Plank"])
        #expect(moves.first?.detail == "35 lb · 0:40" && moves.first?.note == "Elbows in")
        #expect(moves[1].detail == "15 reps")
    }

    @Test("rounds are no strength sets: they set no best and move no weight in the program")
    func noStrength() throws {
        let workout = try started([
            Self.squat, HIITMove(exerciseID: "kettlebell-swing", name: "Swing", loadLb: 53, amount: .reps(20)),
        ])
        doAll(workout)
        let result = try #require(log.finish(workout))
        #expect(result.bests.isEmpty)
        let stats = try container.mainContext.fetch(FetchDescriptor<ExerciseStats>())
        #expect(stats.allSatisfy { $0.bestE1RMLb == nil })
        let swing = try #require(result.nextTimes.first { $0.exerciseID == "kettlebell-swing" })
        #expect(swing.loadLb == 53 && swing.reps == Bounds(min: 20, max: 20))
    }

    @Test("Do this again brings back the rounds and rests")
    func again() throws {
        let workout = try started()
        doAll(workout)
        _ = log.finish(workout)
        let again = try #require(log.again(workout, for: nil))
        #expect(again.isHIIT)
        #expect(again.orderedExercises.map(\.sets.count) == [3, 3, 3])
        #expect(again.orderedExercises.first?.orderedSets.first?.durationS == 40)
        #expect(again.orderedExercises.first?.note == "Elbows in")
    }

    @Test("another move in its place keeps the time and starts with no weight")
    func swap() throws {
        let workout = try started()
        let squat = try #require(workout.orderedExercises.first)
        let lunge = try #require(Catalog.exercise("bodyweight-lunge"))
        log.swap(squat, for: lunge, athlete: nil)
        let first = try #require(workout.orderedExercises.first)
        #expect(first.exerciseID == "bodyweight-lunge" && first.superset == "A" && first.isCircuit)
        #expect(first.orderedSets.allSatisfy { $0.durationS == 40 && $0.loadLb == nil })
    }

    @Test("signing out and in brings the rounds back as they were")
    func account() throws {
        let workout = try started()
        doAll(workout)
        _ = log.finish(workout)
        let record = try #require(SessionRecord(workout: workout, athleteID: AthleteID()))
        #expect(record.exercises.first?.circuit == CircuitRecord(moveRestS: 15, roundRestS: 60))
        let sent = try JSONDecoder().decode(SessionRecord.self, from: JSONEncoder().encode(record))
        let phone = try TopsetStore.makeContainer(inMemory: true)
        let back = Workout.restore(sent, in: phone.mainContext)
        #expect(back.orderedExercises.map(\.circuitRestSeconds) == [15, 15, 15])
        #expect(back.orderedExercises.first?.tracking == .weightTime)
        #expect(back.orderedExercises.first?.orderedSets.first?.durationS == 40)
    }
}
