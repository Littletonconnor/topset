import Contracts
import Testing
import Training

@testable import DesignSystem
@testable import Logging
@testable import Store

extension WhyThisWeightTests {
    /// 78, 82 and 86% of a 355 max, then an easy week.
    @Suite("A percent of a max")
    struct PercentOfMax {
        private static let weeks = [(78.0, 275.0, false), (82, 290, false), (86, 305, false), (65, 230, true)]
            .enumerated().map { index, week in
                ProgramSpec.PercentWeek(week: index + 1, pct: week.0, loadLb: week.1, isLighter: week.2)
            }

        private static func story(
            _ weeks: [ProgramSpec.PercentWeek] = weeks, week: Int, today: Double? = nil
        ) -> WhyThisWeight.Story? {
            let now = weeks.first { $0.week == week }
            var facts = WhyThisWeight.Facts(hasLoad: true, reason: "78% of 355.")
            facts.todayLb = today ?? now?.loadLb
            facts.percent = .init(
                pct: now?.pct ?? 78, maxLb: 355, plannedLb: now?.loadLb ?? 275, nextMaxLb: 365, week: week,
                weeks: weeks)
            return WhyThisWeight.story(facts)
        }

        @Test("the first week starts the climb, with the weeks after it still to come")
        func firstWeek() {
            let story = Self.story(week: 1)
            #expect(story?.title == "275 lb starts the climb")
            #expect(
                story?.line == "Light enough to make every rep, which leaves room to add weight through week 3.")
            #expect(story?.rows.map(\.value) == ["78% of your 355 lb max", "Max goes up to 365 lb"])
            guard case .climb(let stacks, let ahead) = story?.picture else {
                Issue.record("no stacks")
                return
            }
            #expect(stacks.map(\.load) == [275, 290, 305, 230])
            #expect(ahead == [2, 3, 4])
        }

        @Test("each week says where it sits, and the easy one promises no new max")
        func laterWeeks() {
            #expect(Self.story(week: 2)?.title == "290 lb, on the way to 305")
            #expect(Self.story(week: 3)?.title == "305 lb is the heaviest week")
            let easy = Self.story(week: 4)
            #expect(easy?.title == "Easy week at 230 lb")
            #expect(easy?.rows.count == 1)
        }

        @Test("a program that holds one weight claims no climb")
        func flat() {
            let flat = (1...4).map { ProgramSpec.PercentWeek(week: $0, pct: 80, loadLb: 285, isLighter: false) }
            let story = Self.story(flat, week: 1)
            #expect(story?.title == "285 lb every week")
        }

        @Test("a set taken past the plan says what the plan was")
        func overPlan() {
            let story = Self.story(week: 1, today: 285)
            #expect(story?.title == "10 lb over your program")
            #expect(story?.rows.first?.label == "Your program")
        }

        @Test("outside the program the bar stands in for the weeks")
        func noWeeks() {
            let story = Self.story([], week: 0)
            #expect(story?.picture == .lift(loadLb: 275))
            #expect(story?.title == "275 lb, from your max")
        }

        @Test("a long program shows the weeks around this one", arguments: [(1, 1...5), (6, 5...9), (12, 8...12)])
        func longProgram(week: Int, shown: ClosedRange<Int>) {
            let weeks = (1...12).map {
                ProgramSpec.PercentWeek(week: $0, pct: 60 + Double($0), loadLb: 200 + 5 * Double($0), isLighter: false)
            }
            let percent = WhyThisWeight.Percent(
                pct: 70, maxLb: 355, plannedLb: 250, nextMaxLb: 365, week: week, weeks: weeks)
            #expect(WhyThisWeight.shown(percent).map(\.week) == Array(shown))
        }
    }
}
