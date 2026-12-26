import Testing
import Training

@testable import Logging

@Suite("Why this weight")
struct WhyThisWeightTests {
    @Test("Nothing to say gives no Why this weight")
    func nothing() {
        #expect(WhyThisWeight.parts(.init(hasLoad: true)) == nil)
    }

    @Test("A lift with no load yet says how to pick the first one, from the plan's reps and RPE")
    func firstPick() throws {
        let facts = WhyThisWeight.Facts(
            learning: .finding, source: .floor, hasLoad: false,
            reps: Bounds(min: 6, max: 8), rpe: Bounds(min: 7, max: 8),
            reason: "First time. Pick a weight for 8 reps at RPE 8.", decision: .firstTime)
        let parts = try #require(WhyThisWeight.parts(facts))
        #expect(parts.map(\.title) == ["Finding its weight"])
        #expect(
            parts[0].detail
                == "Warm up, then pick a weight you could lift for 8 reps with 2 left (RPE 8). Rate that set and Topset sets the rest from it."
        )
    }

    @Test("A first guess names where it came from")
    func guess() throws {
        let facts = WhyThisWeight.Facts(
            learning: .finding, source: .related, fromName: "Barbell Bench Press", hasLoad: true)
        let detail = try #require(WhyThisWeight.parts(facts)?.first?.detail)
        #expect(detail.hasPrefix("A first guess from your Barbell Bench Press."))
    }

    @Test("Settling in says what locks the lift in")
    func settling() throws {
        let parts = try #require(WhyThisWeight.parts(.init(learning: .settling, source: .history, hasLoad: true)))
        #expect(parts.map(\.title) == ["Settling in"])
        #expect(parts[0].detail != nil)
    }

    @Test("Each progression decision gets its own title over today's line")
    func decisions() {
        let titles: [(NextTargetResult.Decision, String)] = [
            (.addLoad, "Moving up"), (.addReps, "Adding reps"), (.hold, "Same weight"), (.drop, "Going lighter"),
            (.deload, "Lighter today"), (.firstTime, "First time"), (.addTime, "Going further"),
        ]
        for (decision, title) in titles {
            let part = WhyThisWeight.parts(.init(hasLoad: true, reason: "Hit 10, 10, 10.", decision: decision))?.first
            #expect(part?.title == title)
            #expect(part?.reason == "Hit 10, 10, 10.")
            #expect(part?.detail != nil)
        }
    }

    @Test("First sets a step heavier say the lift moves one set at a time")
    func oneSetAtATime() {
        let facts = WhyThisWeight.Facts(
            hasLoad: true, reason: "Hit 15, 15, 15. Set 1 goes to 20 lb, the rest stay at 15.", decision: .addLoad,
            oneSetAtATime: true)
        #expect(WhyThisWeight.parts(facts)?.map(\.title) == ["One set at a time"])
    }

    @Test("A reason from elsewhere: a break, a lighter day, or the line alone")
    func otherReasons() {
        let reason = "6 weeks since last time. Starting at 185."
        let back = WhyThisWeight.parts(.init(hasLoad: true, reason: reason, back: true))
        #expect(back?.first?.title == "Back after a break")
        let lighter = WhyThisWeight.parts(.init(hasLoad: true, reason: reason, deload: true))
        #expect(lighter?.first?.title == "Lighter today")
        let plain = WhyThisWeight.parts(.init(hasLoad: true, reason: "Starting near your Squat: 185."))?.first
        #expect(plain == WhyThisWeight.Part(title: "Today's target", reason: "Starting near your Squat: 185."))
    }

    @Test("A floor pull under plate height says to set up on blocks, after the rest")
    func blocks() {
        let parts = WhyThisWeight.parts(
            .init(learning: .settling, source: .history, hasLoad: true, onBlocks: true))
        #expect(parts?.map(\.title) == ["Settling in", "Set up on blocks"])
    }
}

extension WhyThisWeightTests {
    @Test("a lifter who counts reps left is asked for reps left, never RPE")
    func repsLeft() throws {
        let facts = WhyThisWeight.Facts(
            learning: .finding, hasLoad: true, reason: "Hit 8, 8 at RPE 9.", decision: .hold, effort: .repsLeft)
        let parts = try #require(WhyThisWeight.parts(facts))
        #expect(parts.first?.detail?.contains("reps you had left") == true)
        #expect(parts.last?.reason == "Hit 8, 8 with 1 left.")
        #expect(!parts.contains { ($0.detail ?? "").contains("RPE") })
    }

    @Test("a new lifter's barbell lift moves up on its reps, before the top of the range")
    func linear() {
        let up = WhyThisWeight.parts(.init(hasLoad: true, reason: "Up.", decision: .addLoad, linear: true))?.first
        #expect(up?.detail?.hasSuffix("Newer lifters add weight before reps.") == true)
        let hold = WhyThisWeight.parts(.init(hasLoad: true, reason: "Same.", decision: .hold, linear: true))?.first
        #expect(hold?.detail?.contains("top of the range") == false)
    }
}
