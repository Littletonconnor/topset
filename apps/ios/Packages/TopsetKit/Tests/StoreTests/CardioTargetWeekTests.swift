import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("This week towards a cardio target")
struct CardioTargetWeekTests {
    private let container: ModelContainer
    private let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Thursday noon.
    private var now: Date { WeekDays(containing: .now).interval.start.addingTimeInterval(3.5 * 86_400) }

    private func did(_ exerciseID: String, minutes: Double, daysAgo: Double) {
        log.logRun(
            RunEntry(
                exerciseID: exerciseID, startedAt: now.addingTimeInterval(-daysAgo * 86_400), metres: 3000,
                seconds: minutes * 60))
    }

    @Test("adds up every kind of cardio since Monday, and reads a usual week from the ones before")
    func reads() {
        did(RunExercises.walk, minutes: 30, daysAgo: 1)
        did("rowing-machine", minutes: 12, daysAgo: 2)
        did(RunExercises.walk, minutes: 60, daysAgo: 7)
        did(RunExercises.walk, minutes: 90, daysAgo: 14)
        let week = CardioTargetWeek.read(in: container.mainContext, now: now)
        #expect(week == CardioTargetWeek(minutes: 42, usual: 75, daysLeft: 4))
    }

    @Test("a lifter with no cardio starts the week at 0, with no usual week")
    func empty() {
        let week = CardioTargetWeek.read(in: container.mainContext, now: now)
        #expect(week == CardioTargetWeek(minutes: 0, usual: nil, daysLeft: 4))
    }
}
