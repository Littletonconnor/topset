import Contracts
import Foundation
import Store
import SwiftData
import Testing

@testable import Home

struct WidgetSnapshotBuilderTodayTests {
    @Test func printsASetAsWeightTimesReps() {
        #expect(WidgetSnapshotBuilder.figure(loadLb: 315, reps: 5) == "315 × 5")
        #expect(WidgetSnapshotBuilder.figure(loadLb: 187.5, reps: nil) == "187.5 × –")
        #expect(WidgetSnapshotBuilder.figure(loadLb: nil, reps: 12) == "12 reps")
        #expect(WidgetSnapshotBuilder.figure(loadLb: nil, reps: 1) == "1 rep")
        #expect(WidgetSnapshotBuilder.figure(loadLb: 0, reps: 8) == "8 reps")
    }

    @Test("the week's flags follow a day moved to another date")
    @MainActor
    func movedDay() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let monday = try #require(LocalDate.date(from: "2026-12-14"))
        let plan = ProgramSpec(
            name: "One day", goal: "strength", weeks: 4,
            days: [ProgramDay(dayKey: "", name: "Push", weekday: .wed, prescriptions: [])])
        let program = book.start(plan, startOn: monday)
        let days = (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: monday) }
        #expect(WidgetSnapshotBuilder.planned(program, on: days).firstIndex(of: true) == 2)
        let day = try #require(program.current?.plan.days.first)
        _ = try #require(book.changeThisWeek([.moveDay(to: "2026-12-18")], day: day, in: program, at: monday))
        let flags = WidgetSnapshotBuilder.planned(program, on: days)
        #expect(flags.indices.filter { flags[$0] } == [4])
    }
}
