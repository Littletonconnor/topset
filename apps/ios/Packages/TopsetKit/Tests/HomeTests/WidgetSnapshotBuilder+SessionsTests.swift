import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Home
@testable import Store

/// Temporary: the same reads timed on main and on this branch, on one Mac.
@MainActor
@Suite("Speed bench", .serialized)
struct SpeedBench {
    private func time(_ name: String, _ work: () async -> Void) async {
        await work()
        var times: [Double] = []
        for _ in 0..<15 {
            var watch = Stopwatch()
            await work()
            times.append(watch.lap())
        }
        times.sort()
        let line = String(format: "BENCH %@ median %.2f min %.2f\n", name, times[7], times[0])
        let file = URL(filePath: "/tmp/topset-bench.txt")
        let old = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
        try? (old + line).write(to: file, atomically: true, encoding: .utf8)
    }

    @Test("bench")
    func bench() async throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        DemoSeed.apply("year", to: context)
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: .now)?.start ?? .now
        DemoSeed.runClaudeProgram(startOn: monday.addingTimeInterval(-21 * 86_400), in: context, at: .now)
        try context.save()
        await time("open_lift") { _ = await ExerciseHistoryQuery.load("back-squat", from: container) }
        let since = Date.now.addingTimeInterval(-182 * 86_400)
        await time("history_lifts") { _ = await LiftTrendQuery.load(since: since, from: container) }
        await time("widgets_main") {
            // A context of its own, so nothing is in memory yet, as at launch.
            _ = WidgetSnapshotBuilder.snapshot(in: ModelContext(container), lifts: [])
        }
        let program = try #require(try context.fetch(ProgramQuery.all()).first { $0.status == .active })
        let day = try #require(program.current?.plan.days.first)
        let book = ProgramBook(context: context)
        await time("open_day") { _ = book.opening(day, in: program) }
        await time("calendar_x100") { for _ in 0..<100 { _ = program.calendar } }
        await time("home_data") { _ = await HomeData.load(from: container, now: .now) }
        await time("start_workout") {
            let log = WorkoutLog(context: context)
            log.discard(log.start(day, for: nil))
        }
        await time("missed_day") { _ = await book.missedDay(at: .now) }
        await time("finish_week") { _ = FinishWeek.read(context, now: .now) }
        await time("check_in") { _ = await CheckInBuilder.due(in: container, at: .now) }
        await time("own_sets") { _ = await OwnSetsReader.due(in: container, at: .now) }
        await time("max_steps") { _ = await MaxSteps.due(in: container, at: .now) }
    }
}
