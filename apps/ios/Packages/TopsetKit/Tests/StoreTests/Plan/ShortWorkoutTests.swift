import Contracts
import Foundation
import Testing

@testable import Store

@Suite("Today's workout in less time")
struct ShortWorkoutTests {
    static let upper = ProgramDay(
        dayKey: "upper", name: "Upper", weekday: nil,
        prescriptions: [
            ("barbell-bench-press", 4, 180), ("barbell-row", 4, 150), ("overhead-press", 3, 150),
            ("lat-pulldown", 3, 120), ("barbell-curl", 3, 90),
        ].enumerated().map { index, lift in
            Prescription(
                slotKey: "upper.\(index + 1)", exerciseID: lift.0, sets: lift.1, reps: WireRange(min: 6, max: 8),
                target: .rpe, rpe: WireRange(min: 8, max: 8), restSeconds: lift.2)
        })

    @Test("25 minutes keeps bench, row and press at two sets, and names what is left out")
    func short() {
        let short = ShortWorkout(Self.upper, minutes: 25)
        #expect(short.day.prescriptions.map(\.slotKey) == ["upper.1", "upper.2", "upper.3"])
        #expect(short.day.prescriptions.allSatisfy { $0.sets == 2 })
        #expect(short.leftOut == [Catalog.name("lat-pulldown"), Catalog.name("barbell-curl")])
        #expect(short.leftOutLine?.hasPrefix("Left out today: ") == true)
        #expect(ShortWorkout(Self.upper, minutes: 40).leftOutLine == nil)
    }

    @Test("a muscle being brought up stays before the other lifts")
    func focus() {
        let short = ShortWorkout(Self.upper, minutes: 25, focus: ["biceps"])
        #expect(short.day.prescriptions.map(\.slotKey) == ["upper.1", "upper.2", "upper.5"])
    }

    @Test("the day's length counts the warm-up, and every time on offer is shorter")
    func length() {
        #expect(ShortWorkout.wholeMinutes(Self.upper) == 55)
        #expect(ShortWorkout.choices(for: Self.upper) == [40, 30, 25, 20])
    }
}
