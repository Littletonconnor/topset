import Foundation
import Testing
import Training

@testable import Store

@Suite("How far a lift has come, in words")
struct LiftGainTests {
    private let now = LocalDate.date(from: "2026-12-24") ?? .distantPast

    private func number(_ values: [(String, Double)], assisted: Bool = false) -> LiftNumber {
        let traits = ExerciseTraits(
            tracking: assisted ? .assistedReps : .weightReps, loadingType: assisted ? .machine : .barbell,
            laterality: .bilateral)
        return LiftNumber(
            ExerciseHistory(
                values.map { day, load in
                    let set = SetInput(type: .working, loadLb: load, reps: 5, rpe: nil)
                    return (id: day, date: LocalDate.date(from: day) ?? .distantPast, sets: [set])
                }, traits: traits), bodyweight: false)
    }

    @Test("it counts from the end of the month two back, or one back for someone newer")
    func since() {
        let old = LiftGain(number([("2026-09-01", 100), ("2026-10-28", 200), ("2026-12-21", 222)]), now: now)
        #expect(old?.gained == "22 lb" && old?.words == "since October")
        let newer = LiftGain(number([("2026-11-10", 200), ("2026-12-21", 222)]), now: now)
        #expect(newer?.words == "since November")
        let new = LiftGain(number([("2026-12-07", 200), ("2026-12-21", 210)]), now: now)
        #expect(new?.gained == "10 lb" && new?.words == "since Dec 7")
    }

    @Test("level reads as the same, and a drop is said without an arrow")
    func flat() {
        let same = LiftGain(number([("2026-10-28", 200), ("2026-12-21", 200)]), now: now)
        #expect(same?.gained == nil && same?.words == "Same since October")
        let down = LiftGain(number([("2026-10-28", 200), ("2026-12-21", 192)]), now: now)
        #expect(down?.gained == nil && down?.words == "8 lb lower since October")
    }

    @Test("one easy day is not a drop, and less help is a gain")
    func fair() {
        let easy = LiftGain(
            number([("2026-10-28", 200), ("2026-12-07", 210), ("2026-12-14", 215), ("2026-12-21", 185)]), now: now)
        #expect(easy?.gained == "15 lb")
        let help = LiftGain(number([("2026-10-28", 40), ("2026-12-21", 30)], assisted: true), now: now)
        #expect(help?.gained == "10 lb" && help?.words == "since October")
    }

    @Test("nothing to say with one workout, or none for weeks")
    func none() {
        #expect(LiftGain(number([("2026-12-21", 200)]), now: now) == nil)
        #expect(LiftGain(number([("2026-10-01", 200), ("2026-11-10", 210)]), now: now) == nil)
    }

    @Test("since names the year only for a date before this year")
    func sinceYear() {
        let lastYear = Calendar.current.date(byAdding: .year, value: -1, to: now) ?? now
        #expect(
            LiftGain.sinceText(now, now: now) == "since \(now.formatted(.dateTime.month(.abbreviated).day()))")
        #expect(
            LiftGain.sinceText(lastYear, now: now)
                == "since \(lastYear.formatted(.dateTime.month(.abbreviated).day().year()))")
    }

    @Test("a share is of the weight itself, but of the est. max for help or a belt")
    func share() {
        let squat = LiftGain(number([("2026-10-28", 200), ("2026-12-21", 220)]), now: now)
        #expect(squat?.share(strength: 0.02) == 0.1)
        let help = LiftGain(number([("2026-10-28", 40), ("2026-12-21", 30)], assisted: true), now: now)
        #expect(help?.share(strength: 0.05) == 0.05)
    }
}
