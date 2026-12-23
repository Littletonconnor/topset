import Foundation
import Testing
import Training

@testable import Contracts
@testable import Friends

@MainActor
@Suite("A friend's row")
struct FriendNewsTests {
    private func workout(
        _ athlete: String, metres: Double? = nil, lifts: [FriendLiftRecord] = [],
        date: String = "2026-12-20"
    ) -> FriendWorkoutRecord {
        FriendWorkoutRecord(
            sessionID: "ses_\(athlete)", athleteID: athlete, displayName: "Riley Chen", name: "Push", localDate: date,
            minutes: 50, metres: metres, lifts: lifts, cheeredBy: [], cheered: false)
    }

    private func friend(_ id: String) -> FriendRecord {
        FriendRecord(
            athleteID: id, displayName: "Riley Chen", me: false, friendsSince: nil,
            week: FriendWeekRecord(trained: 2, planned: 4))
    }

    @Test("a workout goes by its name, a walk and a run by how far")
    func titles() {
        let walk = workout("r", metres: 4989, lifts: [.init(exerciseID: "walk", topSet: nil, newBest: false)])
        let run = workout("r", metres: 4989, lifts: [.init(exerciseID: "outdoor-run", topSet: nil, newBest: false)])
        #expect(FriendNews.headline(workout("r")) == "Riley trained Push")
        var unnamed = workout("r")
        unnamed.name = "Workout"
        #expect(FriendNews.headline(unnamed) == "Riley trained")
        #expect(FriendNews.title(workout("r")) == "Push")
        #expect(FriendNews.headline(walk) == "Riley walked \(FriendsText.distance(4989))")
        #expect(FriendNews.title(run) == "\(FriendsText.distance(4989)) run")
    }

    @Test("a new best leads the row, and a friend with nothing shared has their week")
    func details() {
        let bench = FriendLiftRecord(
            exerciseID: "barbell-bench-press", topSet: .init(loadLb: 205, reps: 6, rpe: 8), newBest: true)
        let row = FriendLiftRecord(exerciseID: "barbell-row", topSet: nil, newBest: false)
        let best = FriendNews(friend: friend("r"), workout: workout("r", lifts: [row, bench]))
        #expect(best.lift == bench)
        #expect(FriendNews.best(bench, unit: .pounds).hasSuffix("205 lb × 6"))
        #expect(best.best == FriendNews.best(bench))
        #expect(best.line()?.hasPrefix("Push · ") == true)
        #expect(FriendNews(friend: friend("r"), workout: workout("r", lifts: [row])).best == nil)
        #expect(FriendNews(friend: friend("r"), workout: nil).line() == "2 of 4 days")
    }

    @Test("whoever trained last comes first, then everyone else in the server's order")
    func order() {
        let me = FriendRecord(athleteID: "me", displayName: "Sam", me: true, friendsSince: nil, week: nil)
        let tab = FriendsTabRecord(
            people: [me, friend("a"), friend("b"), friend("c")], latest: [workout("c"), workout("a"), workout("c")],
            strength: [])
        #expect(FriendNews.all(tab).map(\.id) == ["c", "a", "b"])
    }

    @Test("a friend who trained after your cheer trained with it, until the day after")
    func landed() {
        let next = workout("r", date: "2026-12-20")
        var before = workout("r", date: "2026-12-18")
        before.sessionID = "ses_before"
        let tab = { (cheered: Bool) in
            before.cheered = cheered
            return FriendsTabRecord(people: [friend("r")], latest: [next, before], strength: [])
        }
        #expect(FriendNews.landed(tab(true), today: "2026-12-21") == next)
        #expect(FriendNews.landed(tab(true), today: "2026-12-22") == nil)
        #expect(FriendNews.landed(tab(false), today: "2026-12-21") == nil)
        let walk = workout("r", metres: 3000, date: "2026-12-19")
        var walked = tab(true)
        walked.latest = [next, walk, before]
        #expect(FriendNews.landed(walked, today: "2026-12-21") == next)
        walked.latest = [walk, before]
        #expect(FriendNews.landed(walked, today: "2026-12-20") == nil)
        #expect(FriendNews.withCheer(next) == "Riley trained with your cheer")
    }
}
