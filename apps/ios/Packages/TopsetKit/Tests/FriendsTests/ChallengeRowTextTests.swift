import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@Suite("Challenge rows")
struct ChallengeRowTextTests {
    private func member(_ name: String, me: Bool = false, _ edit: (inout ChallengeMemberRecord) -> Void = { _ in })
        -> ChallengeMemberRecord
    {
        var member = ChallengeMemberRecord(
            athleteID: "ath_\(name)", displayName: name, me: me, state: .joined, score: nil, gainPct: nil,
            level: nil, trained: nil, planned: nil)
        edit(&member)
        return member
    }

    private func challenge(
        _ id: String, _ kind: ChallengeKind, state: ChallengeRecord.State = .running,
        members: [ChallengeMemberRecord]
    ) -> ChallengeRecord {
        ChallengeRecord(
            id: id, kind: kind, exerciseID: nil, startsOn: "2026-12-14", endsOn: "2026-12-20", state: state,
            invitedBy: members[0].athleteID, canPause: false, members: members)
    }

    @Test("rows read needs you, then running, then waiting on a friend")
    func order() {
        let waiting = challenge(
            "a", .week, state: .invited, members: [member("Ana", me: true), member("Ben") { $0.state = .invited }])
        let needsYou = challenge(
            "b", .week, state: .invited, members: [member("Ben"), member("Ana", me: true) { $0.state = .invited }])
        let running = challenge("c", .league, members: [member("Ana", me: true), member("Ben")])
        let all = ChallengesRecord(invites: [waiting, needsYou], running: [running], past: [], trophies: [])
        #expect(ChallengeRowText.ordered(all).map(\.id) == ["b", "c", "a"])
        #expect(ChallengeRowText.detail(waiting, today: "2026-12-14") == "Sent · waiting for Ben")
    }

    @Test("a week names the friend and shows both scores, the larger bar full")
    func week() {
        let week = challenge(
            "c", .week, members: [member("Ana", me: true) { $0.score = 120 }, member("Ben Cole") { $0.score = 240 }])
        #expect(ChallengeRowText.title(week) == "Workouts duel with Ben")
        #expect(ChallengeRowText.detail(week, today: "2026-12-17").hasPrefix("You 120 · Ben 240 · "))
        let bars = ChallengeRowText.bars(week)
        #expect(bars?.mine == 0.5)
        #expect(bars?.theirs == 1)
        // The bars show the score, so the words beside them say only the time.
        #expect(ChallengeRowText.hasGraphic(week))
        #expect(!ChallengeRowText.detail(week, today: "2026-12-17", besideGraphic: true).contains("240"))
    }

    @Test("before anyone scores there is no bar to draw")
    func noScoreYet() {
        let week = challenge(
            "c", .week, members: [member("Ana", me: true) { $0.score = 0 }, member("Ben") { $0.score = 0 }])
        #expect(!ChallengeRowText.hasGraphic(week))
    }

    @Test("a week together fills each bar with that person's own days")
    func both() {
        let both = challenge(
            "c", .both,
            members: [
                member("Ana", me: true) {
                    $0.trained = 1
                    $0.planned = 4
                },
                member("Ben") {
                    $0.trained = 2
                    $0.planned = 2
                },
            ])
        let bars = ChallengeRowText.bars(both)
        #expect(bars?.mine == 0.25)
        #expect(bars?.theirs == 1)
    }

    @Test("a league says your place, never a bar")
    func league() {
        let league = challenge(
            "c", .league,
            members: [
                member("Ana", me: true) { $0.score = 200 }, member("Ben") { $0.score = 300 },
                member("Cy") { $0.score = 100 },
            ])
        #expect(ChallengeRowText.place(league) == 2)
        #expect(ChallengeRowText.detail(league, today: "2026-12-17").hasPrefix("You’re 2nd this week · "))
        #expect(ChallengeRowText.title(league) == "Workouts race with Ben and 1 more")
        #expect(ChallengeRowText.bars(league) == nil)
        #expect(ChallengeRowText.fill(league) == nil)
        #expect(!ChallengeRowText.hasGraphic(league))
    }

    @Test("a goal together fills one bar with everyone's days")
    func goal() {
        let goal = challenge(
            "c", .goal,
            members: [
                member("Ana", me: true) {
                    $0.trained = 3
                    $0.planned = 4
                },
                member("Ben") {
                    $0.trained = 1
                    $0.planned = 4
                },
            ])
        #expect(ChallengeRowText.fill(goal) == 0.5)
        #expect(ChallengeRowText.title(goal) == "Workouts together in December")
        #expect(ChallengeRowText.detail(goal, today: "2026-12-17").hasPrefix("4 of 8 days · "))
    }

    @Test("signed gains use a real minus")
    func signed() {
        #expect(ChallengeRowText.signed(2.14) == "+2.1%")
        #expect(ChallengeRowText.signed(-0.4) == "−0.4%")
    }
}

@Suite("Challenge guide")
struct ChallengeGuideTests {
    @Test("every kind has a line, a length and three steps")
    func complete() {
        for kind in ChallengeKind.allCases {
            #expect(!ChallengeGuide.line(kind).isEmpty)
            #expect(!ChallengeGuide.length(kind).isEmpty)
            #expect(ChallengeGuide.steps(kind).count == 3)
        }
        #expect(Set(ChallengeGuide.lifting + ChallengeGuide.running) == Set(ChallengeKind.allCases))
    }

    @Test(
        "the start sheet splits the kinds into one friend or a group; a month's miles together is a monthly group now")
    func sides() {
        let friend = ChallengeGuide.kinds(.friend)
        let group = ChallengeGuide.kinds(.group)
        let all = friend.lifting + friend.running + group.lifting + group.running
        #expect(Set(all) == Set(ChallengeKind.allCases.filter { $0 != .milesGoal }))
        #expect(all.count == ChallengeKind.allCases.count - 1)
        let groupRuns: [ChallengeKind] = group.running
        #expect(groupRuns == [.milesRace])
        for kind in friend.lifting + friend.running { #expect(ChallengeGuide.who(kind) == .friend) }
        for kind in group.lifting + group.running { #expect(ChallengeGuide.who(kind) == .group) }
        #expect(ChallengeGuide.shortName(.duel) == "A lift")
        #expect(ChallengeText.kindName(.milesGoal) == "Miles together")
        for kind in ChallengeKind.allCases { #expect(!ChallengeGuide.short(kind).isEmpty) }
    }

    @Test("the empty screen's swipe set holds every kind once, lifting first, each with who, length and a start")
    func gallery() {
        #expect(ChallengeGuide.gallery.count == ChallengeKind.allCases.count)
        #expect(Set(ChallengeGuide.gallery) == Set(ChallengeKind.allCases))
        #expect(Array(ChallengeGuide.gallery.prefix(5)).allSatisfy { ChallengeGuide.lifting.contains($0) })
        #expect(ChallengeGuide.galleryDetail(.week) == "One friend · 7 days")
        #expect(ChallengeGuide.galleryDetail(.league) == "Up to 12 people · 12 weeks")
        #expect(ChallengeGuide.galleryDetail(.milesGoal) == "A group · every month")
        #expect(ChallengeGuide.galleryLine(.milesGoal) == "One \(ChallengeArrival.distanceWord) goal, every month.")
        #expect(ChallengeGuide.startTitle(.goal) == "Start workouts together")
        #expect(ChallengeGuide.startTitle(.miles) == "Start a \(ChallengeArrival.distanceWord) duel")
        for kind in ChallengeGuide.gallery { #expect(ChallengeGuide.startTitle(kind).hasPrefix("Start ")) }
    }

    @Test("how it works shows once per kind")
    func once() throws {
        let defaults = try #require(UserDefaults(suiteName: "ChallengeGuideTests"))
        defaults.removePersistentDomain(forName: "ChallengeGuideTests")
        #expect(ChallengeGuide.isNew(.duel, defaults: defaults))
        ChallengeGuide.markSeen(.duel, defaults: defaults)
        #expect(!ChallengeGuide.isNew(.duel, defaults: defaults))
        #expect(ChallengeGuide.isNew(.week, defaults: defaults))
    }
}
