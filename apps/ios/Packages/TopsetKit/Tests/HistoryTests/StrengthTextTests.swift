import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("A lift's level in words")
struct StrengthTextTests {
    private func lift(_ change: (inout OwnStrength.Lift) -> Void) -> LiftStanding {
        LiftStandingTests.standing(LiftStandingTests.lift(LiftStandingTests.bench, change))
    }

    @Test("a level says how far the next one is")
    func level() {
        let header = StrengthText.header(lift { $0.levelSet = LiftStandingTests.set(230) })
        #expect(header.title == "Intermediate")
        #expect(header.detail?.hasSuffix("lb to Advanced") == true)
    }

    @Test("just short of the next bar is one more, never none")
    func close() {
        let line =
            LiftLevel.thresholds(
                LiftStandingTests.bench, lifter: .init(scale: .men, bodyweightLb: 180, age: 31))?[3] ?? 0
        let header = StrengthText.header(lift { $0.levelSet = LiftStandingTests.set(line - 0.1) })
        #expect(header.detail == "1 lb to Advanced")
    }

    @Test("moving up today says so in place of the next level")
    func up() {
        let header = StrengthText.header(
            lift {
                $0.levelSet = LiftStandingTests.set(230)
                $0.before = LiftStandingTests.set(200)
            })
        #expect(header.detail == "Up from Novice today")
    }

    @Test("a lift without levels leads with the gain, then the est. max")
    func gains() {
        func header(_ change: (inout OwnStrength.Lift) -> Void) -> StrengthText.Header {
            StrengthText.header(LiftStandingTests.standing(LiftStandingTests.lift("leg-press", change)))
        }
        #expect(header { $0.gain = 9.2 } == .init(title: "9% stronger", detail: "In 12 weeks"))
        #expect(header { $0.bestE1RMLb = 400 } == .init(title: "400 lb", detail: "Est. max"))
    }

    @Test("the card says what to do next, and a lift without levels how much stronger it got")
    func card() {
        let missing = LiftStandingTests.standing(nil, details: LifterDetails())
        #expect(StrengthText.card(missing) == .init(title: "Find your level", detail: "Add your details"))
        let known = lift { $0.levelSet = LiftStandingTests.set(230) }
        #expect(StrengthText.card(known) == StrengthText.header(known))
        #expect(StrengthText.stronger(9.2) == "9% stronger in 12 weeks")
        #expect(StrengthText.stronger(0.4) == nil && StrengthText.stronger(nil) == nil)
    }

    @Test("only a gain of half a percent or more shows, rounded")
    func gain() {
        #expect(StrengthText.gain(6.4) == "6% in 12 weeks")
        #expect(StrengthText.gain(0.4) == nil && StrengthText.gain(-2) == nil && StrengthText.gain(nil) == nil)
    }

    @Test("the question about a set names its day once that isn't today")
    func ask() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try #require(LocalDate.date(from: "2026-12-24", calendar: calendar))
        func ask(_ day: String) -> String {
            StrengthText.ask(
                .init(setID: "s", loadLb: 115, reps: 7, localDate: day), now: now, calendar: calendar)
        }
        #expect(ask("2026-12-24") == "How hard was today’s set?")
        #expect(ask("2026-12-22") == "How hard was Tuesday’s set?")
    }

    @Test("which sets count reads in RPE, or in reps left for a first-year lifter")
    func counts() {
        #expect(StrengthText.counts(.rpe) == "10 reps or fewer, at RPE 8 or more")
        #expect(StrengthText.counts(.repsLeft) == "10 reps or fewer, with 2 or fewer left")
    }

    @Test("the lifter's details on one line, without the ones they left out")
    func details() {
        #expect(StrengthText.details(LiftStandingTests.details) == "Male, 180 lb, 31")
        #expect(StrengthText.details(LifterDetails(sex: "female")) == "Female")
    }

    @Test("the example works the lifter's own set through to their level; a Beginner's has only a top")
    func example() throws {
        let steps = try #require(StrengthText.example(lift { $0.levelSet = LiftStandingTests.set(230) }))
        #expect(steps.map(\.label) == ["Best set", "Est. max", "Intermediate"])
        #expect(steps.last?.value == "from 221 lb")
        let beginner = try #require(StrengthText.example(lift { $0.levelSet = LiftStandingTests.set(90) }))
        #expect(beginner.last?.value.hasPrefix("under ") == true)
    }
}
