import Contracts
import Testing

@testable import Friends

@Suite("A record's ranking")
struct RecordBoardTests {
    @Test("the lifter holds it only when nobody is level with them")
    func holds() throws {
        #expect(try LeaderboardSample.board(.pullUps, [("Sam", 14), ("Jo", 11)]).isMine)
        let level = try LeaderboardSample.board(.pullUps, [("Sam", 14), ("Jo", 14)])
        #expect(!level.isMine)
        #expect(level.rows.map(\.place) == [1, 1])
    }

    @Test("the one to challenge is the nearest above, or for whoever leads the next one down")
    func rival() throws {
        let third = try LeaderboardSample.board(.pullUps, [("Jo", 14), ("Maya", 12), ("Sam", 9), ("Riley", 3)])
        #expect(third.rival?.id == "Maya")
        #expect(try LeaderboardSample.board(.pullUps, [("Sam", 14), ("Jo", 11)]).rival?.id == "Jo")
        #expect(try LeaderboardSample.board(.pullUps, [("Jo", 11)]).rival?.id == "Jo")
        #expect(try LeaderboardSample.board(.pullUps, [("Sam", 11)]).rival == nil)
    }

    @Test("a friend who keeps weights private is named and never ranked")
    func hidden() throws {
        let board = try LeaderboardSample.board(
            .lift, [("Sam", 300)], exerciseID: "deadlift", hidden: ["Maya"])
        #expect(board.rows.map(\.id) == ["Sam"])
        #expect(board.hidden.map(\.id) == ["Maya"])
    }
}
