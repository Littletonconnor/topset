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

    @Test("a workouts race says what is left before who is ahead")
    func workouts() {
        #expect(RaceText.standing(race((2, 3), (3, 4))) == "One each to a full bar")
        #expect(RaceText.standing(race((1, 3), (2, 4))) == "2 each to a full bar")
        #expect(RaceText.standing(race((3, 3), (4, 4))) == "Both bars are full")
        #expect(RaceText.standing(race((3, 3), (2, 4))) == "Your bar is full")
        #expect(RaceText.standing(race((1, 3), (3, 4))) == "Riley is ahead")
        #expect(RaceText.standing(race((2, 3), (1, 4))) == "You’re ahead")
        #expect(RaceText.standing(race((1, 2), (2, 4))) == "You’re level")
    }

    @Test("a row says where it stands and how long is left, or whom it waits for")
    func rows() {
        let on = race((2, 3), (3, 4))
        #expect(RaceText.detail(on, today: "2026-12-24") == "One each to a full bar · 3 days left")
        #expect(RaceText.detail(on, today: "2026-12-20") == "Starts Monday")
        #expect(RaceText.detail(race((0, 3), (0, 4), stage: .sent), today: "2026-12-24") == "Waiting for Riley")
        #expect(
            RaceText.invite(on, today: "2026-12-24")
                == "Fullest bar by Sunday, each on your own plan. One each to a full bar.")
    }
}
