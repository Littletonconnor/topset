import DesignSystem
import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("What got better")
struct WeekGainsTests {
    static func lift(_ name: String, from: (Double, Int), to: (Double, Int)) -> WeeklyCheckIn.LiftResult {
        .init(
            exerciseID: name, name: name, start: GoalSet(loadLb: from.0, reps: from.1),
            now: GoalSet(loadLb: to.0, reps: to.1))
    }

    @Test("a lift says the weight it gained, or the reps at the same weight or a lighter one")
    func gained() {
        #expect(WeekGains.gained(Self.lift("a", from: (250, 5), to: (255, 5))) == "+\(loadLabel(5))")
        #expect(WeekGains.gained(Self.lift("a", from: (170, 7), to: (170, 8))) == "+1 rep")
        #expect(WeekGains.gained(Self.lift("a", from: (205, 5), to: (200, 8))) == "+3 reps")
    }

    @Test("three lifts are pictured, and the rest are named in a line")
    func rest() {
        let lifts = ["A", "B", "C", "D", "E"].map { Self.lift($0, from: (100, 5), to: (105, 5)) }
        #expect(WeekGains.figures(lifts).map(\.id) == ["A", "B", "C"])
        #expect(WeekGains.rest(lifts) == "Also up: D and E")
        #expect(WeekGains.rest(Array(lifts.prefix(3))) == nil)
    }

    @Test("one lift stands alone, and with none up the lift the week is about does")
    func picture() {
        let row = Self.lift("barbell-row", from: (170, 7), to: (170, 8))
        #expect(WeekGains.picture([row], instead: "deadlift") == .lifter("barbell-row"))
        #expect(WeekGains.picture([], instead: "deadlift") == .lifter("deadlift"))
        #expect(
            WeekGains.picture([row, row], instead: "deadlift")
                == .lifts([.init("barbell-row", sets: 0), .init("barbell-row", sets: 0)]))
    }
}
