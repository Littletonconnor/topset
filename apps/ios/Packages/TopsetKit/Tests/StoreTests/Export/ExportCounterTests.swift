import Foundation
import HistoryFiles
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Counting an export")
struct ExportCounterTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        let text = """
            Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,Notes,Workout Notes,RPE
            2024-03-02 07:41:12,Push,1h,Bench Press (Barbell),1,182.5,8,0,0,,,8
            2024-03-02 07:41:12,Push,1h,Bench Press (Barbell),2,182.5,7,0,0,,,9
            """
        HistoryImporter(context: container.mainContext).apply(
            try HistoryFile.read(text, unit: .pounds), fileName: "strong.csv")
        try container.mainContext.save()
    }

    @Test("A range counts its workouts and logged sets; an empty one names the last workout")
    func counts() async throws {
        let counter = ExportCounter(modelContainer: container)
        let march = ExportRange.months.interval(from: date(2024, 3), through: date(2024, 3))
        let inside = try #require(await counter.count(march))
        #expect(inside.range == march)
        #expect(inside.workouts == 1)
        #expect(inside.sets == 2)
        #expect(inside.lastWorkout == nil)
        let april = ExportRange.months.interval(from: date(2024, 4), through: date(2024, 4))
        let outside = try #require(await counter.count(april))
        #expect(outside.workouts == 0)
        #expect(outside.first == nil)
        #expect(outside.lastWorkout == inside.first)
    }

    @Test("Counting two years of training stays within a few frames, off the main actor")
    func countIsFast() async throws {
        let lifts = ["Bench Press (Barbell)", "Squat (Barbell)", "Deadlift (Barbell)", "Overhead Press (Barbell)"]
        var lines = ["Date,Workout Name,Exercise Name,Set Order,Weight (lbs),Reps"]
        for day in 0..<300 {
            let date = String(format: "2025-%02d-%02d 07:00:00", 1 + day / 28, 1 + day % 28)
            for lift in lifts {
                for set in 1...5 { lines.append("\(date),Day \(day),\(lift),\(set),\(135 + day % 50),5") }
            }
        }
        let file = try HistoryFile.read(lines.joined(separator: "\n"))
        HistoryImporter(context: container.mainContext).apply(file, fileName: "two-years.csv")
        try container.mainContext.save()
        let counter = ExportCounter(modelContainer: container)
        let clock = ContinuousClock()
        var times: [Duration] = []
        for _ in 0..<5 {
            let start = clock.now
            let summary = try #require(await counter.count(nil))
            times.append(clock.now - start)
            #expect(summary.workouts == 301)
        }
        let fastest = try #require(times.min())
        // Off the main actor, so no frame waits on it; this keeps the number on screen prompt.
        #expect(fastest < .milliseconds(100), "count took \(fastest)")
    }

    private func date(_ year: Int, _ month: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: 15, hour: 12)) ?? .distantPast
    }
}
