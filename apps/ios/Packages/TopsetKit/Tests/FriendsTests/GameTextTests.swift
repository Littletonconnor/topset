import DesignSystem
import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("What the games say")
struct GameTextTests {
    private let now = Date.now

    private func member(_ id: String, _ name: String) -> ChallengeMemberRecord {
        ChallengeMemberRecord(athleteID: id, displayName: name, me: id == "me", state: .joined)
    }

    private var three: [ChallengeMemberRecord] {
        [member("maya", "Maya Okafor"), member("me", "Sam"), member("jo", "Jo Park")]
    }

    /// On this week, with the server's word on how it stands.
    private func race(
        _ kind: ChallengeKind, _ members: [ChallengeMemberRecord], _ set: (inout ChallengeRecord) -> Void
    ) throws -> Race {
        var challenge = ChallengeRecord(
            id: "chl_1", kind: kind, exerciseID: nil, startsOn: LocalDate.string(for: now.addingTimeInterval(-86_400)),
            endsOn: LocalDate.string(for: now.addingTimeInterval(5 * 86_400)), state: .running, invitedBy: "maya",
            canPause: false, members: members)
        challenge.several = members.count > 2
        set(&challenge)
        return try #require(Race(challenge, week: .empty))
    }

    private func ball(_ holder: String, canThrow: Bool = false) throws -> Race {
        try race(.ball, three) {
            $0.ball = BallRecord(
                holderID: holder, fromID: "jo", since: now, canThrow: canThrow, toIDs: ["maya"])
        }
    }

    @Test("the ball says who has it, and asks who gets it once the lifter has trained")
    func holding() throws {
        #expect(GameText.headline(try ball("maya")) == "Maya has the ball")
        let mine = try ball("me")
        #expect(GameText.headline(mine) == "You’ve got the ball" && mine.isMyTurn && mine.catchers.isEmpty)
        #expect(GameText.note(mine, now: now).hasPrefix("Jo threw it to you today. Finish a workout"))
        let ready = try ball("me", canThrow: true)
        #expect(GameText.headline(ready) == "Who gets the ball?")
        #expect(ready.catchers.map(\.id) == ["maya"], "not straight back")
        #expect(ready.throwing(to: nil).throwingTo == "maya" && mine.throwing(to: "maya").throwingTo == nil)
    }

    private func bingo(_ squares: [Int], line: [Int]? = nil) throws -> Race {
        var people = three
        (people[1].squares, people[1].line) = (squares, line)
        return try race(.bingo, people) {
            $0.card = [
                .sets15, .cardio30, .newBest, .twoMiles, .workout, .before9, .newExercise, .twoInThree, .weekend,
            ]
        }
    }

    @Test("bingo counts how far the closest row is, and starts what would finish it")
    func squares() throws {
        #expect(GameText.headline(try bingo([])) == "Three in a row wins")
        #expect(GameText.headline(try bingo([0, 5])) == "Two squares from bingo")
        let close = try bingo([4, 7])
        #expect(GameText.headline(close) == "One square from bingo" && close.bingoWantsCardio)
        #expect(try !bingo([0, 4]).bingoWantsCardio)
        #expect(GameText.headline(try bingo([1, 4, 7], line: [1, 4, 7])) == "Bingo")
        #expect(GameText.figure(close.me, kind: .bingo) == "2 squares")
    }

    private func sun(_ height: Double, morning: Double, lift: Double = 0.2) throws -> Race {
        try race(.sun, three) {
            $0.sun = SunRecord(height: height, byMorning: morning, lift: lift, setOn: nil)
        }
    }

    @Test("the sun says how high it is, and when one workout saves it")
    func height() throws {
        #expect(GameText.headline(try sun(0.9, morning: 0.8)) == "High in the sky")
        #expect(GameText.headline(try sun(0.2, morning: 0.1)) == "Getting low")
        let low = try sun(0.1, morning: -0.05)
        #expect(GameText.headline(low) == "Almost down" && low.isMyTurn && low.gap < 0)
        #expect(GameText.note(low) == "One workout from anyone keeps it up tonight.")
        #expect(GameText.note(try sun(0.1, morning: -0.3)).hasPrefix("It takes more than one"))
    }

    private func relay(_ holder: Int?, _ done: [Double]) throws -> Race {
        var people = three
        for index in people.indices {
            (people[index].legM, people[index].metres) = (3000, done[index])
            people[index].baton = index == holder
        }
        return try race(.relay, people) { _ in }
    }

    @Test("a relay says how far is left, who has the baton and who is next")
    func baton() throws {
        let mine = try relay(1, [3000, 1000, 0])
        #expect(GameText.headline(mine) == "\(FriendsText.distance(2000, tenths: true)) to hand over")
        #expect(GameText.rows(mine).map(\.side.id) == ["maya", "me", "jo"], "as they carry it")
        #expect(GameText.rows(mine).first?.detail == "Done")
        #expect(GameText.rows(mine).last?.detail == "\(FriendsText.distance(3000, tenths: true)) leg")
        #expect(GameText.note(try relay(0, [10, 0, 0])).hasPrefix("You’re next, once Maya"))
        #expect(GameText.headline(try relay(2, [3000, 3000, 5])) == "Jo has the baton")
        #expect(GameText.headline(try relay(nil, [3000, 3000, 3000])) == "You reached the flag")
    }

    @Test("legs lie end to end along the trail, with the flag at the end")
    func course() throws {
        let race = try relay(1, [3000, 1000, 0])
        let course = RelayCourse(race.sides, order: race.game.order)
        #expect(course.walkers.map(\.metres) == [3000, 4000, 6000])
        #expect(course.way.marks == [3000, 6000] && course.way.finish == 9000)
        #expect(course.way.reached == 4000 && course.way.mineFrom == 3000 && course.way.hasBaton)
        #expect(RelayCourse(race.sides.map { $0.arriving(false) }, order: race.game.order).way.reached == 0)
    }

    private func match(
        caller: String, move: MatchMove? = nil, target: Int? = nil, answer: ChallengeMemberRecord.MatchAnswer? = nil
    ) throws -> Race {
        var people = Array(three.prefix(2))
        (people[1].target, people[1].answer, people[1].letters) = (target, answer, 2)
        if caller == "me", move != nil { people[0].target = 12 }
        return try race(.match, people) {
            $0.match = MatchRecord(
                round: 3, callerID: caller, move: move, amount: move == nil ? nil : 12,
                dueAt: now.addingTimeInterval(86_400))
        }
    }

    @Test("Match me says whose turn it is and what the call comes to")
    func turns() throws {
        #expect(GameText.headline(try match(caller: "me")) == "Your call")
        #expect(GameText.headline(try match(caller: "maya")) == "Waiting for Maya’s call")
        let mine = try match(caller: "maya", move: .pushUp, target: 20)
        #expect(GameText.headline(mine) == "Your turn: 20" && mine.owesAnswer && mine.isMyTurn)
        #expect(
            GameText.note(mine).hasPrefix("Maya did 12 push-ups. 20 push-ups is the same share of your best. Answer by")
        )
        #expect(GameText.headline(try match(caller: "maya", move: .plank, target: 90)) == "Your turn: 1:30")
        #expect(GameText.headline(try match(caller: "me", move: .pushUp)) == "Waiting for Maya")
        #expect(try !match(caller: "maya", move: .pushUp, target: 20, answer: .match).isMyTurn)
        #expect(GameText.figure(mine.me, kind: .match) == "2 letters")
    }

    @Test("a call is the same share of everyone's best, in whole reps or 5 seconds")
    func shares() {
        #expect(MatchMove.pushUp.target(amount: 20, best: 25, theirs: 15) == 12)
        #expect(MatchMove.pushUp.target(amount: 30, best: 25, theirs: 15) == 15, "never past their best")
        #expect(MatchMove.plank.target(amount: 60, best: 120, theirs: 45) == 25)
        #expect(MatchMove.pushUp.target(amount: 1, best: 100, theirs: 10) == 1)
    }

    @Test("a game that hasn't started names who is in it and how it goes")
    func before() throws {
        let race = try race(.bingo, three) { _ in }
        #expect(!race.hasStarted && GameText.headline(race) == "You, Maya, and Jo")
        #expect(GameText.rows(race).map(\.detail) == ["Is in", "Is in"])
        #expect(GameText.note(race) == GameText.how(race))
    }
}
