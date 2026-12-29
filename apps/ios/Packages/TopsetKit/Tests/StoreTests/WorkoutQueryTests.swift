import Foundation
import Store
import SwiftData
import Testing

@MainActor
@Suite("Workout queries")
struct WorkoutQueryTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A workout with one logged bench set, finished a minute after it starts.
    private func finished(_ name: String, at start: Date) throws -> Workout {
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let workout = log.start(name: name, at: start)
        let entry = log.add(bench, to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 135, reps: 8)
        log.log(set, via: .row, restSeconds: 0, at: start)
        _ = log.finish(workout, at: start.addingTimeInterval(60))
        return workout
    }

    @Test("one day's finished workouts come earliest first, without the running one")
    func onDay() throws {
        let morning = Date(timeIntervalSince1970: 1_797_000_000)
        let first = try finished("Squat", at: morning)
        let second = try finished("Squat", at: morning.addingTimeInterval(600))
        _ = log.start(name: "Upper", at: morning.addingTimeInterval(1200))

        let day = LocalDate.string(for: morning)
        let found = try container.mainContext.fetch(WorkoutQuery.completed(onDay: day))
        #expect(found.map(\.id) == [first.id, second.id])
        #expect(try container.mainContext.fetch(WorkoutQuery.completed(onDay: "1999-01-01")).isEmpty)
    }

    @Test("a workout's own sheet reads that one alone, though another was done the same day")
    func byID() throws {
        let morning = Date(timeIntervalSince1970: 1_797_000_000)
        let lifting = try finished("Workout C", at: morning)
        _ = try finished("Treadmill Walk", at: morning.addingTimeInterval(600))
        let found = try container.mainContext.fetch(WorkoutQuery.completed(id: lifting.id))
        #expect(found.map(\.id) == [lifting.id])
    }

    @Test("a window's sets come in one read, and nothing from outside it")
    func setsInWindow() throws {
        let morning = Date(timeIntervalSince1970: 1_797_000_000)
        let inside = try finished("Bench", at: morning)
        _ = try finished("Bench", at: morning.addingTimeInterval(-10 * 86_400))
        let window = DateInterval(start: morning.addingTimeInterval(-3600), duration: 7200)
        let found = try container.mainContext.fetch(WorkoutQuery.sets(in: window))
        #expect(!found.isEmpty)
        #expect(Set(found.map { $0.exercise?.workout?.id }) == [inside.id])
        #expect(found.map(\.position) == found.map(\.position).sorted())
    }
}
