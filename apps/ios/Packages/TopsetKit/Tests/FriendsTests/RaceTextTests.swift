import Contracts
import DesignSystem
import Testing
import Training

@testable import Friends

@MainActor
@Suite("What challenges between two say")
struct RaceTextTests {
    private func race(_ mine: (Int, Int), _ theirs: (Int, Int), stage: Race.Stage = .on) -> Race {
        var race = Race(
            id: "chl_1", kind: .workouts, stage: stage,
            me: .init(id: "me", name: "Sam", me: true, color: .blue),
            friend: .init(id: "r", name: "Riley Chen", me: false, color: .red),
            from: "2026-12-21", to: "2026-12-27")
        race.me.sets = .init(done: mine.0, planned: mine.1)
        race.friend.sets = .init(done: theirs.0, planned: theirs.1)
        return race
    }

    private func lift(_ mine: Double, _ theirs: Double, stage: Race.Stage = .on) -> Race {
        var race = Race(
            id: "chl_2", kind: .lift, exerciseID: "back-squat", stage: stage,
            me: .init(id: "me", name: "Sam", me: true, color: .blue),
            friend: .init(id: "r", name: "Riley Chen", me: false, color: .red),
            from: "2026-12-21", to: "2027-01-17")
        (race.me.gain, race.friend.gain) = (mine, theirs)
        return race
    }

    @Test("the day after the last says its result is on its way, never who is ahead")
    func over() {
        let race = race((2, 4), (3, 4))
        #expect(!race.isOver(on: "2026-12-27"))
        #expect(race.isOver(on: "2026-12-28"))
        #expect(RaceText.title(race, today: "2026-12-27") == RaceText.headline(race))
        #expect(RaceText.title(race, today: "2026-12-28") == "Result on its way")
        #expect(!self.race((2, 4), (3, 4), stage: .sent).isOver(on: "2026-12-28"))
    }

    @Test("whoever has done more of their own plan pulls ahead, and both plans done is worth saying")
    func workouts() {
        #expect(RaceText.standing(race((20, 52), (29, 45))) == "Riley’s pulling ahead")
        #expect(RaceText.standing(race((40, 52), (29, 45))) == "You’re pulling ahead")
        #expect(RaceText.standing(race((10, 20), (20, 40))) == "You’re tied")
        #expect(RaceText.standing(race((52, 52), (45, 45))) == "You both finished your plans")
        #expect(RaceText.left(race((31, 52), (29, 45)).me) == "21 sets to go")
        #expect(RaceText.left(race((52, 52), (29, 45)).me) == nil)
        #expect(RacePage.note(race((31, 52), (29, 45))) == "21 sets to go. Sets past your plan don’t pull.")
    }

    @Test("one lift is said in percent, and level to the tenth it is written to")
    func gains() {
        #expect(RaceText.standing(lift(3.2, 1.9)) == "Your bar’s higher")
        #expect(RaceText.standing(lift(1.9, 3.2)) == "Riley’s bar is higher")
        #expect(RaceText.standing(lift(3.21, 3.19)) == "You’re tied")
        #expect(RaceText.figure(lift(3.2, 1.9).me, kind: .lift) == "+3.2%")
        #expect(RaceText.gain(0) == "0%")
        #expect(RaceText.gain(-1.4) == "−1.4%")
    }

    @Test("all cardio is said in minutes, and by how many")
    func minutes() {
        var race = Race(
            id: "chl_3", kind: .minutes, stage: .on, me: .init(id: "me", name: "Sam", me: true, color: .blue),
            friend: .init(id: "r", name: "Riley Chen", me: false, color: .red), from: "2026-12-21", to: "2026-12-27")
        #expect(RaceText.standing(race) == "You’re tied")
        (race.me.minutes, race.friend.minutes) = (95, 70)
        #expect(RaceText.standing(race) == "You’re 25 min ahead")
        #expect(RaceText.title(race, today: "2026-12-24") == "You’re 25 min ahead")
        #expect(RaceText.figure(race.me, kind: .minutes) == "95 min")
        #expect(RaceText.detail(race, today: "2026-12-24") == "All cardio with Riley · 3 days left")
    }

    @Test("the headline on distance agrees with the two distances under it")
    func distance() {
        var race = Race(
            id: "chl_4", kind: .distance, stage: .on, me: .init(id: "me", name: "Sam", me: true, color: .blue),
            friend: .init(id: "r", name: "Riley Chen", me: false, color: .red), from: "2026-12-21", to: "2026-12-27")
        let symbol = DistanceUnit.long.symbol()
        let metres = { (long: Double) in long * symbol.metres }
        (race.me.metres, race.friend.metres) = (metres(3.16), metres(6.44))
        #expect(RaceText.figure(race.me, kind: .distance) == "3.2 \(symbol.rawValue)")
        #expect(RaceText.figure(race.friend, kind: .distance) == "6.4 \(symbol.rawValue)")
        #expect(RaceText.standing(race) == "You’re 3.2 \(symbol.rawValue) behind")
        (race.me.metres, race.friend.metres) = (metres(3.16), metres(3.24))
        #expect(RaceText.standing(race) == "You’re tied")
        (race.me.metres, race.friend.metres) = (metres(24.4), metres(23.6))
        #expect(RaceText.figure(race.me, kind: .distance) == "24.4 \(symbol.rawValue)")
        #expect(RaceText.standing(race) == "You’re 0.8 \(symbol.rawValue) ahead")
    }

    @Test("one nobody has answered leads with whose answer it waits for, never a score")
    func headline() {
        #expect(RaceText.headline(race((20, 52), (29, 45))) == "Riley’s pulling ahead")
        #expect(RaceText.headline(race((20, 52), (29, 45), stage: .sent)) == "Waiting for Riley")
        #expect(RaceText.headline(race((20, 52), (29, 45), stage: .asked)) == "Riley challenged you")
        let sent = race((0, 52), (0, 45), stage: .sent)
        #expect(RaceText.detail(sent, today: "2026-12-21") == "Tug of war · Starts once they answer")
        #expect(RaceText.start(sent, today: "2026-12-21") == "Starts the day Riley says yes, and runs for 7 days.")
        #expect(RaceText.start(sent, today: "2026-12-20") == "Starts Monday if Riley says yes.")
    }

    @Test("a card says where it stands, what it is on and how long is left")
    func cards() {
        let on = race((20, 52), (29, 45))
        #expect(RaceText.title(on, today: "2026-12-24") == "Riley’s pulling ahead")
        #expect(RaceText.title(on, today: "2026-12-20") == "You and Riley")
        #expect(RaceText.detail(on, today: "2026-12-24") == "Tug of war with Riley · 3 days left")
        #expect(RaceText.detail(on, today: "2026-12-20") == "Tug of war · Starts Monday")
    }

    @Test("an invite says who it is between and until when")
    func invites() {
        #expect(RaceText.invited(race((20, 52), (29, 45)), today: "2026-12-24") == "1 v 1 · Ends Sunday")
        #expect(RaceText.invited(race((0, 52), (0, 45)), today: "2026-12-20") == "1 v 1 · Starts Monday")
        #expect(RaceText.terms(race((20, 52), (29, 45)), today: "2026-12-24") == "Tug of war, by Sunday")
        #expect(RaceText.terms(lift(0, 0), today: "2026-12-24").hasSuffix(", by Jan 17"))
        #expect(RaceText.when(race((0, 52), (0, 45)), today: "2026-12-20") == "from Dec 21 to Dec 27")
        #expect(RaceText.when(race((0, 52), (0, 45)), today: "2026-12-27") == "today")
    }
}
