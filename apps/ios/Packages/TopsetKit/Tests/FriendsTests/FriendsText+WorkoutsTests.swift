import Foundation
import Store
import Testing
import Training

@testable import Contracts
@testable import Friends

@MainActor
@Suite("A friend's workouts in words")
struct FriendsTextWorkoutsTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }
    /// A Friday.
    private var now: Date { LocalDate.date(from: "2026-12-25", calendar: calendar) ?? .now }

    private func workout(_ day: String) -> FriendWorkoutRecord {
        FriendWorkoutRecord(
            sessionID: "ses_r", athleteID: "r", displayName: "Riley Chen", name: "Push", localDate: day,
            minutes: 52, metres: nil, lifts: [])
    }

    private func friend(shares: Bool = true, days: [String] = []) -> FriendRecord {
        FriendRecord(
            athleteID: "r", displayName: "Riley Chen", me: false, friendsSince: nil,
            week: shares ? FriendWeekRecord(trained: 0, planned: 3) : nil, days: days)
    }

    private func newest(_ news: FriendNews) -> String? { FriendsText.newest(news, now: now, calendar: calendar) }

    @Test("today and yesterday by name, then the weekday, then the date")
    func when() {
        let when = { FriendsText.when($0, now: now, calendar: calendar) }
        #expect(when("2026-12-25") == "today")
        #expect(when("2026-12-26") == "today", "a friend further east is already on tomorrow")
        #expect(when("2026-12-24") == "yesterday")
        #expect(!when("2026-12-19").contains("19"))
        #expect(when("2026-12-18").contains("18"))
        #expect(FriendsText.when("2026-12-25", starting: true, now: now, calendar: calendar) == "Today")
    }

    @Test("a row says the newest workout, else the last day, else that they keep it private")
    func rows() {
        #expect(newest(FriendNews(friend: friend(), workout: workout("2026-12-24"))) == "Push, yesterday")
        let idle = friend(days: ["2026-10-05", "2026-12-01"])
        #expect(newest(FriendNews(friend: idle, workout: nil))?.hasPrefix("Last workout ") == true)
        #expect(newest(FriendNews(friend: friend(shares: false), workout: nil)) == "Keeps workouts private")
        #expect(newest(FriendNews(friend: friend(), workout: nil)) == nil)
    }

    @Test("the header says who trained last, everyone from that day, and is quiet when nobody has")
    func trained() {
        let maya = FriendRecord(
            athleteID: "m", displayName: "Maya", me: false, friendsSince: nil, week: nil, days: [])
        func trained(_ day: String) -> String? {
            FriendsText.trained(
                [FriendNews(friend: friend(), workout: workout(day)), FriendNews(friend: maya, workout: workout(day))],
                now: now, calendar: calendar)
        }
        #expect(trained("2026-12-25") == "Riley and Maya trained today")
        #expect(trained("2026-12-22")?.hasPrefix("Riley and Maya trained on ") == true)
        #expect(
            FriendsText.trained(
                [
                    FriendNews(friend: friend(days: ["2026-12-24"]), workout: nil),
                    FriendNews(friend: maya, workout: nil),
                ],
                now: now, calendar: calendar) == "Riley trained yesterday")
        #expect(FriendsText.trained([FriendNews(friend: maya, workout: nil)], now: now, calendar: calendar) == nil)
    }

    @Test("a workout's line and its top set")
    func details() {
        #expect(
            FriendsText.details(workout("2026-12-24"), now: now, calendar: calendar) == "Yesterday, 52 min")
        let set = FriendLiftRecord.TopSet(loadLb: 205, reps: 5, rpe: 8)
        #expect(FriendsText.topSet(set, unit: .pounds, effort: .rpe) == "205 lb × 5 @ 8")
    }

    @Test("a workout opens only when there are lifts to see")
    func opens() {
        var push = workout("2026-12-24")
        #expect(!FriendWorkoutRow.opens(push))
        push.lifts = [FriendLiftRecord(exerciseID: "back-squat", newBest: false)]
        #expect(FriendWorkoutRow.opens(push))
        push.metres = 4989
        #expect(!FriendWorkoutRow.opens(push))
    }
}
