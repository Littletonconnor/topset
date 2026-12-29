import Contracts
import Foundation
import Store
import Testing
import Training

@testable import Home

@Suite("Today lineup")
struct TodayLineupTests {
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

    @Test("a lift that opens lighter than its last top set, for more reps, isn't there to beat it")
    func lighterDay() {
        func press(_ load: Double) -> ProgramDay {
            var press = slot("overhead-press")
            press.target = .load(lb: load)
            return ProgramDay(dayKey: "e", name: "Workout E", weekday: nil, prescriptions: [press])
        }
        let lastSets = ["overhead-press": [set(120, 5)]]
        #expect(TodayLineup.beat(press(110), lastSets: lastSets) == nil)
        #expect(TodayLineup.beat(press(120), lastSets: lastSets)?.text == "Beat \(loadText(120)) × 5")
    }

    @Test("a lift moved up by a harder one says where its weight comes from, in place of the set to beat")
    func fromHarder() {
        let day = ProgramDay(
            dayKey: "a", name: "Workout C", weekday: nil, prescriptions: ["pull-up", "push-press"].map(slot))
        let words = "From your Overhead Press, 115 × 7"
        let beat = TodayLineup.fromHarder(OpeningDay(day: day, fromHarder: ["push-press": words]))
        #expect(beat == TodayLineup.Beat(exerciseID: "push-press", text: words))
        #expect(TodayLineup.fromHarder(OpeningDay(day: day)) == nil)
    }

    @Test("a set to beat, or a line over the lifts, takes one lift's room so Start stays in view")
    func lineupRoom() {
        let lifts = ["barbell-bench-press", "pull-up", "back-squat", "leg-press", "leg-extension", "seated-leg-curl"]
        func day(_ count: Int) -> ProgramDay {
            ProgramDay(dayKey: "a", name: "Upper", weekday: nil, prescriptions: lifts.prefix(count).map(slot))
        }
        let beat = TodayLineup.Beat(exerciseID: "back-squat", text: "Beat 185 × 6")
        #expect(TodayLineup.shown(of: day(6), beat: nil, under: nil) == 5)
        #expect(TodayLineup.shown(of: day(6), beat: beat, under: nil) == 4)
        #expect(TodayLineup.shown(of: day(5), beat: beat, under: nil) == 5)
        #expect(TodayLineup.shown(of: day(5), beat: nil, under: "Two sets of each lift to start.") == 4)
    }
}
