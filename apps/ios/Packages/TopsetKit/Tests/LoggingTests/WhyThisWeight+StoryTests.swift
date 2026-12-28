import Store
import Testing
import Training

@testable import DesignSystem
@testable import Logging

extension WhyThisWeightTests {
    @Suite("The sheet")
    struct Sheet {
        /// A lift done last time at `last`, 3 sets planned at 6–8 reps.
        private static func climbing(
            from last: Double, to today: Double, got reps: [Int], decision: NextTargetResult.Decision
        ) -> WhyThisWeight.Facts {
            var facts = WhyThisWeight.Facts(
                hasLoad: true, reps: Bounds(min: 6, max: 8), rpe: Bounds(min: 7, max: 8),
                reason: "The rule's own line.",
                decision: decision)
            facts.climbs = true
            (facts.lastLb, facts.lastReps, facts.todayLb, facts.plannedLb) = (last, reps, today, today)
            (facts.plannedSets, facts.nextLb) = (3, today + 5)
            return facts
        }

        private static func stacks(_ story: WhyThisWeight.Story?) -> (loads: [Double], ahead: Set<Int>)? {
            guard case .climb(let stacks, let ahead) = story?.picture else { return nil }
            return (stacks.map(\.load), ahead)
        }

        @Test("a lift going up shows last time, today and next, and the reps that earned it")
        func goingUp() throws {
            let story = try #require(
                WhyThisWeight.story(Self.climbing(from: 190, to: 195, got: [8, 8, 8], decision: .addLoad)))
            let stacks = try #require(Self.stacks(story))
            #expect(stacks.loads == [190, 195, 200])
            #expect(stacks.ahead == [3])
            #expect(story.title == "Up 5 lb")
            #expect(story.line == "You got 8, 8, 8 last time, the top of your range. Reps start again from 6.")
            #expect(story.rows.map(\.label) == ["Today", "Goes up at"])
            #expect(story.rows.map(\.value) == ["195 lb × 6–8", "8, 8, 8"])
        }

        @Test("a lift held on its reps asks for one more")
        func sameWeight() throws {
            let story = try #require(
                WhyThisWeight.story(Self.climbing(from: 155, to: 155, got: [8, 7, 6], decision: .hold)))
            #expect(story.title == "Same weight, more reps")
            #expect(story.line == "You got 8, 7, 6 last time. Add a rep to any set today.")
        }

        @Test("a set under the range, or one left out, comes first")
        func shortSets() {
            let under = WhyThisWeight.story(Self.climbing(from: 155, to: 155, got: [6, 5, 4], decision: .hold))
            #expect(under?.line == "You got 6, 5, 4 last time. Get every set to 6 first.")
            let fewer = WhyThisWeight.story(Self.climbing(from: 155, to: 155, got: [7, 7], decision: .hold))
            #expect(fewer?.line == "You did 2 of 3 sets last time. Do them all today.")
        }

        @Test("a lift held on its effort says so, and never asks for reps it already has")
        func tooHard() {
            let story = WhyThisWeight.story(Self.climbing(from: 155, to: 155, got: [8, 8, 8], decision: .hold))
            #expect(story?.title == "Same weight")
            #expect(story?.line == "The rule's own line.")
            #expect(story?.rows.last?.value == "8, 8, 8, RPE 8 or easier")
        }

        @Test("a lighter day goes back to the weight already earned, with nothing to earn today")
        func lighterDay() {
            var facts = Self.climbing(from: 195, to: 175, got: [8, 8, 8], decision: .addLoad)
            facts.deload = true
            facts.earnedLb = 200
            let story = WhyThisWeight.story(facts)
            #expect(story?.title == "Lighter today")
            #expect(Self.stacks(story)?.loads == [195, 175, 200])
            #expect(story?.rows.map(\.label) == ["Today"])
        }

        @Test("nothing promises a next weight the reps alone don't decide")
        func unknownNext() {
            let facts = Self.climbing(from: 155, to: 155, got: [8, 7, 6], decision: .hold)
            var changes = [facts, facts, facts, facts]
            changes[0].learning = .settling
            changes[1].back = true
            changes[2].movesByReps = false
            changes[3].oneSetAtATime = true
            for changed in changes {
                let story = WhyThisWeight.story(changed)
                #expect(Self.stacks(story)?.loads == [155, 155])
                #expect(Self.stacks(story)?.ahead.isEmpty == true)
                #expect(story?.rows.map(\.label) == ["Today"])
            }
            #expect(WhyThisWeight.story(changes[0])?.notes.map(\.title) == ["Settling in"])
        }

        @Test("a weight today's sets moved says what the plan was, not why it was planned")
        func moved() {
            var facts = Self.climbing(from: 190, to: 205, got: [8, 8, 8], decision: .addLoad)
            facts.plannedLb = 195
            let story = WhyThisWeight.story(facts)
            #expect(story?.title == "Up 15 lb")
            #expect(story?.line == "The plan was 195 lb. The weight has moved since you started.")
        }

        @Test("a new lifter's barbell lift goes up at the bottom of the range")
        func linear() {
            var facts = Self.climbing(from: 95, to: 100, got: [6, 6, 6], decision: .addLoad)
            facts.linear = true
            let story = WhyThisWeight.story(facts)
            #expect(story?.line == "You got 6, 6, 6 last time, every rep you planned.")
            #expect(story?.rows.last?.value == "6, 6, 6")
        }

        @Test("a first guess stands beside its bar and names where it came from")
        func firstGuess() {
            var facts = WhyThisWeight.Facts(
                learning: .finding, source: .related, fromName: "Back Squat", hasLoad: true,
                reps: Bounds(min: 5, max: 8), decision: .firstTime)
            facts.todayLb = 185
            let story = WhyThisWeight.story(facts)
            #expect(story?.picture == .lift(loadLb: 185))
            #expect(story?.title == "A first guess from your Back Squat")
            #expect(story?.rows.map(\.value) == ["185 lb × 5–8", "Set by today's sets"])
            facts.effort = .repsLeft
            #expect(WhyThisWeight.story(facts)?.line?.contains("reps you had left") == true)
        }

        @Test("a line from a program or an AI stands under the weight itself")
        func otherReason() {
            var facts = WhyThisWeight.Facts(hasLoad: true, reason: "Starting near your Squat: 185.")
            facts.todayLb = 185
            #expect(WhyThisWeight.story(facts)?.title == "185 lb today")
        }
    }
}
