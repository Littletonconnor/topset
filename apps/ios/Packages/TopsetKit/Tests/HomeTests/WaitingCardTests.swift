import Foundation
import Testing
import Training

@testable import Home
@testable import Store

@Suite("Waiting under Today's card")
struct WaitingCardTests {
    private func review(week: Int, next: BlockCheckIn? = nil) -> WeeklyCheckIn {
        var review = WeeklyCheckIn(
            programID: "prg_1", programName: "Upper Lower", week: week, weeks: 6, firstDay: .now, lastDay: .now,
            daysDone: 4, daysPlanned: 4, goals: [], muscles: [])
        review.nextBlock = next
        return review
    }

    @Test("a finished week says how it went")
    func week() {
        #expect(WeekWentRow.headline(review(week: 3)) == "How week 3 went")
        #expect(WeekWentRow.detail(review(week: 3)) == "4 of 4 workouts")
    }

    @Test("the last week asks what's next and says when the program ends")
    func lastWeek() {
        let now = Date.now
        let next = BlockCheckIn(
            programID: "prg_1", programName: "Upper Lower", weeks: 6, endsOn: now,
            startsOn: now.addingTimeInterval(86_400))
        #expect(WeekWentRow.headline(review(week: 6, next: next)) == "What’s next?")
        #expect(WeekWentRow.detail(review(week: 6, next: next), now: now) == "Upper Lower ends today")
    }
}
