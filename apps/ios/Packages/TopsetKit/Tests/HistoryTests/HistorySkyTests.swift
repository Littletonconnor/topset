import DesignSystem
import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("The top of History")
struct HistorySkyTests {
    private let calendar = Calendar.current
    private var now: Date { DateComponents(calendar: calendar, year: 2026, month: 12, day: 20, hour: 12).date ?? .now }

    /// A lift whose weight, or reps, went from one figure to the other this month.
    private func lift(_ id: String, _ from: Double, _ to: Double, inReps: Bool = false) -> HistorySky.Lift {
        let traits = ExerciseTraits(
            tracking: inReps ? .reps : .weightReps, loadingType: inReps ? .bodyweight : .barbell,
            laterality: .bilateral)
        let days = [(13, from), (1, to)].map { ago, figure in
            (
                id: "\(ago)", date: calendar.date(byAdding: .day, value: -ago, to: now) ?? now,
                sets: [
                    SetInput(
                        type: .working, loadLb: inReps ? nil : figure, reps: inReps ? Int(figure) : 5, rpe: nil)
                ]
            )
        }
        let number = LiftNumber(ExerciseHistory(days, traits: traits), bodyweight: inReps)
        return .init(id: id, standing: .init(number: number, gain: LiftGain(number, now: now)))
    }

    private func sky(_ lifts: [HistorySky.Lift], unit: WeightUnit = .pounds) -> HistorySky {
        let first = calendar.date(byAdding: .day, value: -13, to: now)
        return HistorySky(lifts, answer: nil, first: first, now: now, unit: unit)
    }

    @Test("a pin a lift, a gold plate for every 5 lb it went up, over a blue one")
    func pins() {
        let sky = sky([
            lift("back-squat", 265, 285), lift("barbell-row", 185, 185), lift("barbell-bench-press", 185, 187.5),
        ])
        #expect(sky.title == "2 of 3 lifts up")
        #expect(sky.detail == "Since Dec 7")
        #expect(
            sky.pins == [
                .init(id: "back-squat", label: "Squat", done: 5, best: 4, spoken: "Back Squat, up 20 lb since Dec 7"),
                .init(id: "barbell-row", label: "Row", done: 1, spoken: "Barbell Row, Same since Dec 7"),
                // Less than a plate still shows.
                .init(
                    id: "barbell-bench-press", label: "Bench", done: 2, best: 1,
                    spoken: "Barbell Bench Press, up 2.5 lb since Dec 7"),
            ])
        #expect(sky.note == "Gold is what you’ve added, a plate for every 5 lb.")
    }

    @Test("a big gain makes each plate worth more, so no pin overflows")
    func scale() {
        #expect(HistorySky.each(20, unit: .pounds) == 5)
        #expect(HistorySky.each(60, unit: .pounds) == 10)
        #expect(HistorySky.each(20, unit: .kilograms) == 5)
        #expect(HistorySky.each(9_000, unit: .pounds) > 1_000)
    }

    @Test("the first days have no gain to count, so it says how many lifts there are and what gold will be")
    func early() {
        let two = sky([lift("back-squat", 135, 135), lift("barbell-row", 95, 95)])
        #expect(two.title == "2 lifts so far")
        #expect(two.note == "Each 5 lb you add is a gold plate.")
        #expect(sky([lift("back-squat", 135, 145)]).title == "1 lift so far")
    }

    @Test("reps have no plates, and cardio alone keeps the page's own name")
    func nothingToStack() {
        let pullUps = sky([lift("pull-up", 6, 9, inReps: true)])
        #expect(pullUps.pins.isEmpty)
        #expect(pullUps.note == nil)
        #expect(sky([]).title == "History")
        #expect(sky([]).detail == "Since Dec 7")
    }
}
