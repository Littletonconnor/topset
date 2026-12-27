import Contracts
import DesignSystem
import Testing

@testable import Programs

@MainActor
@Suite("A friend's program before it starts")
struct SharedProgramPageTests {
    private func shared(full: Bool = false) -> SharedProgramRecord {
        let days = ["Heavy Upper", "Heavy Lower"].map {
            ProgramDay(dayKey: $0, name: $0, weekday: nil, prescriptions: [])
        }
        return SharedProgramRecord(
            athleteID: "ath_connor", displayName: "Connor Little", full: full,
            plan: ProgramSpec(name: "Strength and Size", goal: "strength", weeks: 8, days: days))
    }

    @Test("it says what they start and with whom")
    func words() {
        #expect(SharedProgramPage.title(shared()) == "Train Strength and Size with Connor")
        #expect(SharedProgramPage.detail(shared()).hasPrefix("2 days a week, 8 weeks. You start at week 1"))
        #expect(SharedProgramPage.title(shared(full: true)) == "Strength and Size")
        #expect(SharedProgramPage.detail(shared(full: true)).contains("just for you"))
    }

    @Test("weights are named before the tap that shares them")
    func sharing() {
        #expect(SharedProgramPage.sharing(shared(), weights: true).contains("workouts and weights"))
        #expect(SharedProgramPage.sharing(shared(), weights: false).contains("lifts left out"))
    }

    @Test("the friend's pin is full, whatever they have done, beside an empty one")
    func pins() {
        let pins = SharedProgramPage.pins(shared())
        #expect(pins.map(\.owner) == [.friend, .open])
        #expect(pins[0].places.allSatisfy { $0.isDone } && !pins[1].places.contains { $0.isDone })
    }
}
