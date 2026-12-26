import Foundation
import HistoryFiles
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: calibration")
struct WorkoutLogCalibrationTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("a lift never logged is still finding its weight")
    func firstTime() throws {
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: log.start(), for: nil)
        #expect(log.calibration(of: entry)?.state == .finding)
        #expect(log.isCalibrating(entry))
    }

    @Test("a lift the catalog doesn't know counts as known: no RPE ask, plain progression")
    func unknownLift() throws {
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: log.start(), for: nil)
        entry.exerciseID = "my-own-lift"
        #expect(log.calibration(of: entry) == nil)
        #expect(log.calibrationState(of: entry) == .calibrated)
        #expect(!log.isCalibrating(entry))
    }

    @Test("a first bench press is guessed from the squats already logged, as the server guesses it")
    func relatedLift() throws {
        let squat = try #require(Catalog.exercise("back-squat"))
        let day: TimeInterval = 86_400
        for index in 0..<3 {
            let date = Date.now.addingTimeInterval(-Double(3 - index) * 3 * day)
            let workout = log.start(at: date)
            let entry = log.add(squat, to: workout, for: nil)
            for set in entry.orderedSets {
                log.update(set, loadLb: 225, reps: 5)
                log.log(set, via: .row, restSeconds: 0, at: date)
                log.rate(set, rpe: 8)
            }
            _ = log.finish(workout, at: date)
        }
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        let calibration = try #require(log.calibration(of: bench))
        #expect(calibration.source == .related)
        #expect(calibration.fromExerciseId == "back-squat")
        #expect(calibration.state == .finding)
        // The live workout asks twice as it opens, reading the history once.
        let workout = try #require(bench.workout)
        let sharing = log.readingOnce()
        #expect(sharing.unsureLifts(in: workout) == log.unsureLifts(in: workout))
        #expect(sharing.unsureLifts(in: workout) == log.unsureLifts(in: workout))
    }

    @Test("a lift's page reads every session, so a lift logged for months without RPE reads as known")
    func everySession() throws {
        let deadlift = try #require(Catalog.exercise("deadlift"))
        let day: TimeInterval = 86_400
        for index in 0..<30 {
            let date = Date.now.addingTimeInterval(-Double(30 - index) * 4 * day)
            let workout = log.start(at: date)
            let entry = log.add(deadlift, to: workout, for: nil)
            for set in entry.orderedSets {
                log.update(set, loadLb: 215, reps: 5)
                log.log(set, via: .row, restSeconds: 0, at: date)
            }
            _ = log.finish(workout, at: date)
        }
        let page = try #require(log.calibration(of: "deadlift"))
        #expect(page.sessions == 30)
        #expect(page.state == .calibrated)
        let entry = log.add(deadlift, to: log.start(), for: nil)
        #expect(log.calibrationState(of: entry) == .calibrated)
    }

    @Test("near-failure sessions count workouts with a set at RPE 9 or harder")
    func nearFailure() throws {
        let entry = log.add(try #require(Catalog.exercise("overhead-press")), to: log.start(), for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 115, reps: 8)
        log.log(set, via: .row, restSeconds: 0)
        #expect(log.nearFailureSessions() == 0)
        log.rate(set, rpe: 9)
        #expect(log.nearFailureSessions() == 1)
    }

    @Test("working out a six-lift workout's calibrating lifts stays quick with years of history")
    func fast() throws {
        let press = try #require(Catalog.exercise("overhead-press"))
        let others = try ["back-squat", "barbell-bench-press", "deadlift", "barbell-row", "pull-up"].map {
            try #require(Catalog.exercise($0))
        }
        // Brought in as one file: logging 300 workouts one tap at a time took half a minute.
        var lines = ["Date,Workout Name,Exercise Name,Weight (lbs),Reps,RPE"]
        for index in 0..<300 {
            let date = Date.now.addingTimeInterval(-Double(300 - index) * 2 * 86_400)
            for _ in 0..<3 {
                lines.append("\(LocalDate.string(for: date)) 07:00:00,Press,Overhead Press (Barbell),115,8,9")
            }
        }
        let file = try HistoryFile.read(lines.joined(separator: "\n"))
        HistoryImporter(context: container.mainContext).apply(file, fileName: "history.csv")
        #expect(log.nearFailureSessions() > 0)
        let today = log.start()
        for exercise in [press] + others { _ = log.add(exercise, to: today, for: nil) }
        let clock = ContinuousClock()
        let times = (0..<10).map { _ in clock.measure { _ = log.calibratingLifts(in: today) } }
        // Read when the workout opens (150 ms to resume) or a lift is added (a tap that writes, 50 ms). The
        // fastest run: the shared runner pausing the test or running other tests beside it only adds to a run.
        #expect(try #require(times.min()) < .milliseconds(50))
    }
}
