import Foundation
import Testing
import Training

@testable import DesignSystem
@testable import Home
@testable import Store

@MainActor
@Suite("Waiting on you")
struct WaitingSectionTests {
    @Test("three rows show, and Show more holds the rest until it is tapped")
    func cap() {
        #expect(WaitingSection.hidden(of: 0, showsAll: false) == 0)
        #expect(WaitingSection.hidden(of: 3, showsAll: false) == 0)
        #expect(WaitingSection.hidden(of: 5, showsAll: false) == 2)
        #expect(WaitingSection.hidden(of: 5, showsAll: true) == 0)
    }

    @Test("the reminder is asked once with the time it would come")
    func reminder() throws {
        let starts = [18 * 60, 18 * 60, 18 * 60].map { UsualStart.Start(minutes: $0, isWeekend: false, day: "") }
        let item = WaitingItem.reminder(try #require(UsualStart(starts))) {}
        #expect(item.title == ReminderText.question(try #require(UsualStart(starts))))
        #expect(item.button == "Remind me")
    }

    private func review(week: Int, next: BlockCheckIn? = nil) -> WeeklyCheckIn {
        var review = WeeklyCheckIn(
            programID: "prg_1", programName: "Upper Lower", week: week, weeks: 6, firstDay: .now, lastDay: .now,
            daysDone: 4, daysPlanned: 4, goals: [], muscles: [])
        review.nextBlock = next
        return review
    }

    @Test("a finished week says how it went")
    func week() {
        #expect(WaitingItem.title(review(week: 3)) == "How week 3 went")
        #expect(WaitingItem.detail(review(week: 3)) == "4 of 4 workouts")
    }

    @Test("the last week asks what's next and says when the program ends")
    func lastWeek() {
        let now = Date.now
        let next = BlockCheckIn(
            programID: "prg_1", programName: "Upper Lower", weeks: 6, endsOn: now,
            startsOn: now.addingTimeInterval(86_400))
        #expect(WaitingItem.title(review(week: 6, next: next)) == "What’s next?")
        #expect(WaitingItem.detail(review(week: 6, next: next), now: now) == "Upper Lower ends today")
    }

    @Test("the coach's answer names the problem and the lift it shows on")
    func coach() {
        var answer = CoachAnswer(kind: .moreSets, key: "more_sets:chest")
        answer.group = .chest
        answer.exerciseId = "barbell-bench-press"
        answer.weeks = 3
        let item = WaitingItem.coach(CoachAdvice(answer, fix: CoachFix(.addSets(2)))) {}
        #expect(item.title == "Your chest needs more sets")
        #expect(item.detail == "Barbell Bench Press stuck 3 weeks")
    }

    @Test("a week with nothing in the way says to change nothing, and why")
    func steady() {
        let steady = CoachSteady(
            exerciseId: "back-squat", set: GoalSet(loadLb: 255, reps: 5), lifts: 3, cleared: .init())
        let item = WaitingItem.steady(steady) {}
        #expect(item.title == "Change nothing this week")
        #expect(item.detail == "Back Squat went up to 255 × 5")
    }

    @Test("body weight is offered to be picked, and read once its goal is over")
    func weight() {
        let offer = WaitingItem.weight(.offer) {}
        #expect(offer.title == "What should your weight do?")
        #expect(offer.button == "Pick")
        let goal = WeightGoal(.hold, startLb: 180, advanced: false, at: .now.addingTimeInterval(-90 * 86_400))
        let done = WaitingItem.weight(.done(WeightTrailRead(goal, days: []))) {}
        #expect(done.title == "You held your weight")
        #expect(done.detail == "12 weeks done. Pick what’s next")
    }

    @Test("a week missed before a max day shows the day a week later, to keep or to move")
    func maxDay() {
        let now = Date.now
        let run = MaxDayRun(
            day: now.addingTimeInterval(30 * 86_400), startedOn: now,
            lifts: [.init(kind: .squat, exerciseID: "back-squat", maxLb: 315)])
        let ask = MaxDayAsk(run: run, hurtID: nil)
        let item = WaitingItem.maxDay(ask, keep: {}, move: {})
        #expect(item.title == "Move max day back a week?")
        #expect(item.detail == "You missed a week of heavy sets.")
        #expect(item.button == "Move it" && item.decline?.title == "Keep it")
        #expect(item.picture != nil)
        #expect(Calendar.current.dateComponents([.day], from: run.date, to: ask.laterDate).day == 7)
    }

    @Test("a lift on hold asks yes or no, and each answer does its own thing")
    func sore() {
        var tapped: [String] = []
        let lift = SoreLift(id: "barbell-bench-press", spot: .shoulder, askAt: .now)
        let item = WaitingItem.sore(lift) {
            tapped.append("no")
        } open: {
            tapped.append("yes")
        }
        #expect(item.title == "Shoulder feeling better?")
        #expect(item.detail == "Bring Barbell Bench Press back")
        #expect(item.button == "Yes")
        item.decline?.action()
        item.open()
        #expect(tapped == ["no", "yes"])
    }
}
