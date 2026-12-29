import Foundation
import Testing
import Training

@testable import DesignSystem
@testable import Home
@testable import Store

@MainActor
@Suite("What waits on Today")
struct WaitingItemTodayTests {
    @Test("the reminder is asked once with the time it would come")
    func reminder() throws {
        let starts = [18 * 60, 18 * 60, 18 * 60].map { UsualStart.Start(minutes: $0, isWeekend: false, day: "") }
        let item = WaitingItem.reminder(try #require(UsualStart(starts))) {}
        #expect(item.title == ReminderText.question(try #require(UsualStart(starts))))
        #expect(item.button == "Remind me")
        guard case .clock(let minutes) = item.picture else {
            Issue.record("The picture is not a clock")
            return
        }
        #expect(item.title.contains(ReminderText.time(minutes)))
    }

    private func review(week: Int, next: BlockCheckIn? = nil) -> WeeklyCheckIn {
        var review = WeeklyCheckIn(
            programID: "prg_1", programName: "Upper Lower", week: week, weeks: 6, firstDay: .now, lastDay: .now,
            daysDone: 4, daysPlanned: 4, goals: [], muscles: [])
        review.nextBlock = next
        return review
    }

    @Test("a version too old says where to go, not what is wrong")
    func update() {
        var opened = false
        let item = WaitingItem.update { opened = true }
        #expect(item.title == "Update Topset" && item.button == "Update")
        item.open()
        #expect(opened)
    }

    @Test("a finished week says how it went")
    func week() {
        let item = WaitingItem.week(review(week: 3)) {}
        #expect(item.title == "How week 3 went")
        #expect(item.detail == "Every workout done")
        #expect(item.button == "See")
    }

    @Test("the last week asks what's next and says when the program ends")
    func lastWeek() {
        let now = Date.now
        let next = BlockCheckIn(
            programID: "prg_1", programName: "Upper Lower", weeks: 6, endsOn: now,
            startsOn: now.addingTimeInterval(86_400))
        #expect(WaitingItem.week(review(week: 6, next: next)) {}.title == "What’s next?")
        #expect(WaitingItem.detail(review(week: 6, next: next), now: now) == "Upper Lower ends today")
    }

    @Test("a week with something to ask names it, in place of how the week went")
    func weekAsks() {
        var ready = review(week: 3)
        ready.change = .weight(.offer)
        #expect(WaitingItem.week(ready) {}.title == "How week 3 went")
        #expect(WaitingItem.week(ready) {}.detail == "What should your weight do?")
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
        guard case .days(let from, let to) = item.picture else {
            Issue.record("The picture is not the two days")
            return
        }
        #expect(Calendar.current.dateComponents([.day], from: from, to: to).day == 7)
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
