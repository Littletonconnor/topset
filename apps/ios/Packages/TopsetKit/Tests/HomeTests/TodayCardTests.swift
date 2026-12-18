import Contracts
import Store
import Testing
import Training

@testable import Home

@Suite("Today card")
struct TodayCardTests {
    private func slot(_ id: String) -> Prescription {
        Prescription(
            slotKey: id, exerciseID: id, sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe,
            rpe: WireRange(min: 8, max: 8), restSeconds: 120)
    }

    private func set(_ load: Double?, _ reps: Int) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: nil)
    }

    @Test("the set to beat sits under the first lift with a last time, skipping timed and assisted lifts")
    func beat() {
        let day = ProgramDay(
            dayKey: "a", name: "Upper", weekday: nil,
            prescriptions: ["plank", "assisted-pull-up", "barbell-bench-press", "pull-up"].map(slot))
        let lastSets = [
            "plank": [set(nil, 1)], "assisted-pull-up": [set(40, 8)],
            "barbell-bench-press": [set(185, 8), set(195, 6)], "pull-up": [set(nil, 9)],
        ]
        let beat = TodayLineup.beat(day, lastSets: lastSets)
        #expect(beat?.exerciseID == "barbell-bench-press")
        #expect(beat?.text == "Beat \(loadText(195)) × 6")
        #expect(TodayLineup.beat(day, lastSets: [:]) == nil)
    }

    @MainActor
    @Test("a day with its lifts listed leads with the week and its length, not a count of what it lists")
    func eyebrow() {
        let day = ProgramDay(
            dayKey: "a", name: "Upper", weekday: nil, prescriptions: ["barbell-bench-press", "pull-up"].map(slot))
        let length = "~\(PlanText.minutes(day)) min"
        let card = TodayCard(today: .today(day: day, week: 3), week: (3, 8), hasAI: false) { _ in }
        #expect(card.eyebrowText == "Week 3 of 8 · \(length)")
        #expect(card.detail == nil)
        let free = TodayCard(today: .today(day: day, week: 1), week: nil, hasAI: false) { _ in }
        #expect(free.eyebrowText == length)
        let next = TodayCard(today: .upNext(day: day, place: 2, of: 4), week: (3, 8), hasAI: false) { _ in }
        #expect(next.eyebrowText == "Up next · week 3 of 8 · \(length)")
        #expect(next.detail == "Day 2 of 4")
    }
}
