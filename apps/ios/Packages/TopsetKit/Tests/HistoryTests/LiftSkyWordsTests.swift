import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("What the sky over a lift says")
struct LiftSkyWordsTests {
    private func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    private func lift(
        _ sets: [[SetInput]], tracking: Tracking = .weightReps, bodyweight: Bool = false
    ) -> LiftDots {
        LiftDots(
            ExerciseHistory(
                sets.enumerated().map { (id: "d\($0.offset)", date: day($0.offset * 7), sets: $0.element) },
                traits: ExerciseTraits(
                    tracking: tracking, loadingType: bodyweight ? .bodyweight : .barbell, laterality: .bilateral)),
            since: .distantPast, bodyweight: bodyweight)
    }

    private func set(_ load: Double?, _ reps: Int) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: 8)
    }

    private func date(_ offset: Int) -> String {
        day(offset).formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    @Test("the weight now, with how it moved")
    func now() {
        let words = LiftSkyWords(lift([[set(135, 8)], [set(145, 8)]]))
        #expect(words.number == "145" && words.unit == "lb")
        #expect(words.change == .better("10 lb", since: LiftGain.sinceText(day(0))))
    }

    @Test("a touched workout is its weight, day and the reps at that weight, short enough for one line")
    func touched() {
        let lift = lift([[set(135, 8), set(135, 7)], [set(145, 6), set(135, 8)]])
        let words = lift.dots.map { LiftSkyWords(lift, touched: $0, now: day(7)) }
        #expect(words[0].number == "135")
        #expect(words[0].change == .note("\(date(0)) · 8, 7 reps"))
        #expect(words[1].change == .note("\(date(7)) · 6 reps"))
    }

    @Test("a build-up of many weights says only the sets at the number above it")
    func buildUp() {
        let sets = [set(135, 5), set(135, 5), set(185, 5), set(225, 3), set(255, 7), set(185, 7), set(255, 5)]
        let heavy = lift([sets])
        #expect(LiftSkyWords(heavy, touched: heavy.dots[0], now: day(0)).change == .note("\(date(0)) · 7, 5 reps"))
        let dip = lift([[set(nil, 12), set(25, 1)]], bodyweight: true)
        #expect(LiftSkyWords(dip, touched: dip.dots[0], now: day(0)).change == .note("\(date(0)) · 1 rep"))
        let pullUp = lift([[set(nil, 9), set(nil, 8)]], bodyweight: true)
        #expect(LiftSkyWords(pullUp, touched: pullUp.dots[0], now: day(0)).change == .note("\(date(0)) · 9, 8 reps"))
        let help = lift([[set(60, 8), set(40, 6)]], tracking: .assistedReps)
        #expect(LiftSkyWords(help, touched: help.dots[0], now: day(0)).change == .note("\(date(0)) · 6 reps"))
    }

    @Test("added weight says so, since the number alone isn't what was lifted")
    func added() {
        #expect(LiftSkyWords(lift([[set(25, 8)]], bodyweight: true)).unit == "lb added")
        #expect(LiftSkyWords(lift([[set(nil, 12)]], bodyweight: true)).unit == "reps")
    }

    @Test("a hold's number is its time, and says what it is")
    func hold() {
        let plank = SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: 65)
        let words = LiftSkyWords(lift([[plank]], tracking: .time, bodyweight: true))
        #expect(words.number == "1:05" && words.unit == "hold")
    }

    @Test("less help is a gain that points down")
    func help() {
        let words = LiftSkyWords(lift([[set(60, 8)], [set(40, 8)]], tracking: .assistedReps))
        #expect(words.unit == "lb help" && words.goesDown)
    }

    @Test("the dot that stands out is the one the number came from")
    func mark() {
        let lift = lift([[set(200, 8)], [set(210, 8)], [set(185, 8)]])
        #expect(lift.mark?.value == 210)
        #expect(LiftSkyWords(lift).number == "210")
    }
}
