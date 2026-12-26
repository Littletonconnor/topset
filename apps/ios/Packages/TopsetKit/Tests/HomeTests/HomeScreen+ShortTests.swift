import Contracts
import Foundation
import Store
import Testing

@testable import Home

@Suite("Short on time on Today")
struct HomeScreenShortTests {
    private func day(_ key: String, lifts: Int = 5) -> ProgramDay {
        ProgramDay(
            dayKey: key, name: key, weekday: nil,
            prescriptions: ["barbell-bench-press", "barbell-row", "overhead-press", "lat-pulldown", "barbell-curl"]
                .prefix(lifts).enumerated().map { index, id in
                    Prescription(
                        slotKey: "\(key).\(index + 1)", exerciseID: id, sets: 4, reps: WireRange(min: 6, max: 8),
                        target: .rpe, rpe: nil, restSeconds: 150)
                })
    }

    @Test("a time picked today cuts today's workout only")
    func onlyToday() {
        var short = ShortState()
        short.pick = .init(minutes: 25, dayKey: "upper", on: "2026-12-24")
        short.arrange(day("upper"), on: "2026-12-24", focus: [])
        #expect(short.workout?.minutes == 25)
        #expect(short.workout?.day.prescriptions.count == 3)
        short.arrange(day("lower"), on: "2026-12-24", focus: [])
        #expect(short.workout == nil)
        short.arrange(day("upper"), on: "2026-12-25", focus: [])
        #expect(short.workout == nil)
    }

    @Test("a picked time is still there when the app comes back")
    func outlivesTheApp() {
        var short = ShortState()
        #expect(ShortState.Pick.from(nil) == nil)
        let pick = ShortState.Pick(minutes: 25, dayKey: "upper", on: "2026-12-24")
        short.pick = ShortState.Pick.from(pick.kept)
        short.arrange(day("upper"), on: "2026-12-24", focus: [])
        #expect(short.workout?.minutes == 25)
    }

    @Test("today's choices go when the lifter signs out")
    func forgotten() throws {
        let defaults = try #require(UserDefaults(suiteName: "today-choices-\(UUID().uuidString)"))
        defaults.set(ShortState.Pick(minutes: 25, dayKey: "upper", on: "2026-12-24").kept, forKey: ShortState.Pick.key)
        defaults.set("upper/2026-12-24", forKey: HomeScreen.wholeDayKey)
        HomeScreen.forgetChoices(in: defaults)
        #expect(defaults.data(forKey: ShortState.Pick.key) == nil)
        #expect(defaults.string(forKey: HomeScreen.wholeDayKey) == nil)
    }

    @Test("a short day, or none, offers no times")
    func nothingToCut() {
        var short = ShortState()
        short.arrange(day("upper", lifts: 1), on: "2026-12-24", focus: [])
        #expect(short.choices.isEmpty)
        short.arrange(nil, on: "2026-12-24", focus: [])
        #expect(short.choices.isEmpty)
        #expect(!HomeToday.rest(next: nil).canBeShort)
    }
}
