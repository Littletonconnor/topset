import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

extension ProgramBookTests {
    private static let bench = "barbell-bench-press"

    /// Bench heavy on one weekday and light on another, three days apart.
    private func twoBenchDays(heavyOn heavy: Weekday, lightOn light: Weekday) -> ProgramSpec {
        var plan = Self.plan
        var days = [plan.days[0], plan.days[0]]
        for (index, pick) in [(heavy, "Heavy", 4, 6), (light, "Light", 8, 10)].enumerated() {
            days[index].weekday = pick.0
            days[index].name = pick.1
            days[index].prescriptions = [days[index].prescriptions[0]]
            days[index].prescriptions[0].reps = WireRange(min: Double(pick.2), max: Double(pick.3))
        }
        plan.days = days
        return plan
    }

    @Test("a lift's page opens it with the reps of the next day that has it, not the last one's")
    func nextOpeningReps() throws {
        let program = book.start(twoBenchDays(heavyOn: .mon, lightOn: .thu), startOn: Self.thisMonday)
        nextLoad(200, for: Self.bench)
        let calendar = try #require(program.calendar)
        let monday = calendar.firstDay.addingTimeInterval(12 * 3600)
        #expect(book.nextOpening(of: Self.bench, at: monday)?.reps == Bounds(min: 4, max: 6))
        let tuesday = monday.addingTimeInterval(86_400)
        #expect(book.nextOpening(of: Self.bench, at: tuesday)?.reps == Bounds(min: 8, max: 10))
        #expect(book.nextOpening(of: Self.bench, at: tuesday)?.loadLb == 200)
        #expect(book.nextOpening(of: "back-squat", at: monday) == nil)
    }

    @Test("a deload week opens a lift lighter on its own page too, and says why")
    func nextOpeningInDeload() throws {
        let start = try #require(Calendar.current.date(byAdding: .day, value: -35, to: Self.thisMonday))
        book.start(Self.plan, startOn: start)
        nextLoad(200, for: Self.bench)
        let lighter = try #require(book.nextOpening(of: Self.bench))
        #expect(lighter.loadLb == 180)
        #expect(lighter.because.hasPrefix("Deload week: lighter weights"))
    }

    @Test("the rule's reason stays with its load, and with a lift that has no load")
    func nextOpeningKeepsReason() throws {
        var plan = Self.plan
        plan.days[0].prescriptions[1].exerciseID = "pull-up"
        plan.days[0].prescriptions[1].target = .bodyweight(addedLb: nil)
        book.start(plan, startOn: Self.thisMonday)
        for (id, load) in [(Self.bench, 200), ("pull-up", nil)] as [(String, Double?)] {
            let stats = ExerciseStats(exerciseID: id, name: "", performedAt: .now)
            stats.nextLoadLb = load
            stats.because = "Hit every rep."
            container.mainContext.insert(stats)
        }
        #expect(book.nextOpening(of: Self.bench)?.because == "Hit every rep.")
        #expect(book.nextOpening(of: "pull-up")?.because == "Hit every rep.")
    }

    @Test("a load this week's change sets doesn't borrow the rule's reason")
    func nextOpeningOwnLoad() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        nextLoad(200, for: Self.bench)
        book.changeThisWeek([.scaleLoad(slotKey: "push-a.1", pct: -10)], day: day, in: program)
        let opening = try #require(book.nextOpening(of: Self.bench, at: Self.thisMonday.addingTimeInterval(43_200)))
        #expect(opening.loadLb == 180)
        #expect(opening.because.isEmpty)
    }

    @Test("a lighter day opens at a weight the lifter's own plates make")
    func nextOpeningOwnPlates() throws {
        try ownPlates()
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        nextLoad(195, for: Self.bench)
        book.changeThisWeek([.scaleLoad(slotKey: "push-a.1", pct: -10)], day: day, in: program)
        let opening = try #require(book.nextOpening(of: Self.bench, at: Self.thisMonday.addingTimeInterval(43_200)))
        #expect(opening.loadLb == 180)
    }

    /// A 40 lb bar and no small plates: every 10 lb, where a usual gym makes every 5.
    func ownPlates() throws {
        let athlete = Profile(context: container.mainContext).create(name: "Sam", account: .none)
        let gym = try #require(athlete.defaultGym)
        gym.barLb = 40
        gym.platesLb = [45, 25, 10]
    }

    @Test("with no program the rule's next target stands")
    func noNextOpening() {
        nextLoad(200, for: Self.bench)
        #expect(book.nextOpening(of: Self.bench) == nil)
    }
}
