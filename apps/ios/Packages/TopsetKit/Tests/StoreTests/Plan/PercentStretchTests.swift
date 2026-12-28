import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Percents a program writes week by week")
struct PercentStretchTests {
    @Test("percents the program writes week by week open each workout, and the max holds to the end")
    func writtenPercents() throws {
        var plan = MaxStepsTests.plan()
        plan.ramp = false
        plan.deload = nil
        plan.weeks = 6
        plan.days[0].prescriptions[0].target = .percentOfE1RM(75, maxLb: 315)
        plan.days[0].prescriptions[0].byWeek = [
            WeekDose(week: 2, pct: 80), WeekDose(week: 3, pct: 85), WeekDose(week: 4, pct: 65),
        ]
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let monday = ProgramCalendar.nextMonday(after: .now)
        let program = book.start(plan, startOn: monday)
        let day = try #require(program.current?.plan.days.first)
        let opened = try (0..<5).map { week in
            let date = try #require(Calendar.current.date(byAdding: .day, value: week * 7, to: monday))
            return book.opening(day, in: program, on: date).day.prescriptions[0]
        }
        #expect(opened.map(\.target.loadLb) == [235, 250, 265, 200, 235])
        #expect(plan.percentWeeks(of: "back-squat", in: 1, gym: .standard).map(\.pct) == [75, 80, 85, 65, 75, 75])
        let stretch = try #require(PercentStretch.all(in: plan).first)
        #expect(stretch.weeks == 1...6)
        #expect(plan.heaviestWeek(of: "back-squat", in: stretch) == 3)
    }

    @Test("a lift on two days shows each day's own weights to that day's workout")
    func eachSlot() throws {
        var plan = MaxStepsTests.plan()
        var light = plan.days[0]
        light.name = "Light squat"
        light.weekday = .thu
        light.prescriptions[0].target = .percentOfE1RM(65, maxLb: 315)
        plan.days.append(light)
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let monday = ProgramCalendar.nextMonday(after: .now)
        let program = book.start(plan, startOn: monday)
        let days = try #require(program.current?.plan.days)
        let shown = days.map { day in
            book.percentWeeks(
                in: WorkoutPlan(
                    programID: program.id, dayKey: day.dayKey, dayName: day.name, week: 1, lastWeek: 8, weekday: nil,
                    date: monday, slotKeys: day.prescriptions.map(\.slotKey)))
        }
        #expect(shown[0][days[0].prescriptions[0].slotKey]?.map(\.pct) == [75, 80, 85, 65])
        #expect(shown[1][days[1].prescriptions[0].slotKey]?.map(\.pct) == [55, 60, 65, 45])
        #expect(shown.allSatisfy { $0.count == 1 })
    }
}
