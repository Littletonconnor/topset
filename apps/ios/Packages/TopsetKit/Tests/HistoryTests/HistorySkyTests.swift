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

    private func sky(_ lifts: [HistorySky.Lift]) -> HistorySky {
        let first = calendar.date(byAdding: .day, value: -13, to: now)
        return HistorySky(lifts, answer: nil, first: first, now: now)
    }

    @Test("a plate for each lift that is up, stamped with how far, the newest first")
    func plates() {
        let sky = sky([
            lift("back-squat", 265, 285), lift("barbell-row", 185, 185), lift("pull-up", 6, 9, inReps: true),
        ])
        #expect(sky.title == "2 of 3 lifts up")
        #expect(sky.detail == "Since Dec 7")
        #expect(
            sky.rack
                == GainRack(
                    [
                        .init(
                            id: "back-squat", name: "Back Squat", figure: "+20", unit: "lb", isGain: true,
                            spoken: "Back Squat, up 20 lb since Dec 7"),
                        .init(
                            id: "pull-up", name: "Pull-Up", figure: "+3", unit: "reps", isGain: true,
                            spoken: "Pull-Up, up 3 reps since Dec 7"),
                    ], isTall: false))
    }

    @Test("before any is up, a plate says where each lift is")
    func early() {
        let two = sky([lift("back-squat", 135, 135), lift("barbell-row", 95, 95)])
        #expect(two.title == "2 lifts so far")
        #expect(
            two.rack
                == GainRack(
                    [
                        .init(
                            id: "back-squat", name: "Back Squat", figure: "135", unit: "lb", isGain: false,
                            spoken: "Back Squat, 135 lb"),
                        .init(
                            id: "barbell-row", name: "Barbell Row", figure: "95", unit: "lb", isGain: false,
                            spoken: "Barbell Row, 95 lb"),
                    ], isTall: false))
        #expect(sky([lift("back-squat", 135, 145)]).title == "1 lift so far")
    }

    @Test("cardio alone has no rack and keeps the page's own name")
    func cardioAlone() {
        #expect(sky([]).rack == nil)
        #expect(sky([]).title == "History")
        #expect(sky([]).detail == "Since Dec 7")
    }
}
