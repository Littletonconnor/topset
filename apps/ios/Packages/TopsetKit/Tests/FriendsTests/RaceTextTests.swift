import Contracts
import DesignSystem
import Testing

@testable import Friends

@MainActor
@Suite("What races say")
struct RaceTextTests {
    private func race(_ mine: (Int, Int), _ theirs: (Int, Int), stage: Race.Stage = .on) -> Race {
        Race(
            id: "chl_1", kind: .workouts, stage: stage,
            me: .init(id: "me", name: "Sam", me: true, color: .blue, done: mine.0, planned: mine.1),
            friend: .init(id: "r", name: "Riley Chen", me: false, color: .red, done: theirs.0, planned: theirs.1),
            from: "2026-12-21", to: "2026-12-27")
    }

    @Test("a workouts race says who is ahead, with both counts, never what each has left")
    func workouts() {
        #expect(RaceText.standing(race((2, 3), (3, 4))) == "Riley is ahead, 3 of 4 to your 2 of 3")
        #expect(RaceText.standing(race((2, 3), (1, 4))) == "You’re ahead, 2 of 3 to Riley’s 1 of 4")
        #expect(RaceText.standing(race((3, 3), (2, 4))) == "You’re ahead, 3 of 3 to Riley’s 2 of 4")
        #expect(RaceText.standing(race((3, 3), (4, 4))) == "Both bars are full")
        #expect(RaceText.standing(race((1, 2), (2, 4))) == "You’re level")
    }

    @Test("a race nobody has answered leads with whose answer it waits for, never a score")
    func headline() {
        #expect(RaceText.headline(race((2, 3), (3, 4))) == "Riley is ahead, 3 of 4 to your 2 of 3")
        #expect(RaceText.headline(race((2, 3), (3, 4), stage: .sent)) == "Waiting for Riley")
        #expect(RaceText.headline(race((2, 3), (3, 4), stage: .asked)) == "Riley wants to race")
    }

    @Test("a row says where it stands and how long is left, or whom it waits for")
    func rows() {
        let on = race((2, 3), (3, 4))
        #expect(RaceText.detail(on, today: "2026-12-24") == "Riley is ahead, 3 of 4 to your 2 of 3 · 3 days left")
        #expect(RaceText.detail(on, today: "2026-12-20") == "Starts Monday")
        #expect(RaceText.detail(race((0, 3), (0, 4), stage: .sent), today: "2026-12-24") == "Waiting for Riley")
        #expect(
            RaceText.invite(on, today: "2026-12-24")
                == "Fullest bar by Sunday, each on your own plan. Riley is ahead, 3 of 4 to your 2 of 3.")
    }
}
