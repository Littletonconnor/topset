import Contracts
import Testing
import Training

@testable import Friends

@Suite("What a record says")
struct RecordTextTests {
    private func bench(_ entries: [(String, Double)]) throws -> RecordBoard {
        try LeaderboardSample.board(.lift, entries, exerciseID: "barbell-bench-press")
    }

    @Test("the gap is between the weights as they are written")
    func gap() throws {
        // 273.6 and 266.4 read 274 and 266.
        #expect(
            RecordText.headline(try bench([("Jo", 273.6), ("Sam", 266.4)]), unit: .pounds) == "8 lb to catch Jo")
        #expect(
            RecordText.headline(try bench([("Sam", 274), ("Jo", 267)]), unit: .pounds) == "7 lb ahead of Jo")
        #expect(
            RecordText.headline(try bench([("Sam", 274.2), ("Jo", 273.9)]), unit: .pounds)
                == "You and Jo are tied")
    }

    @Test("a mile's gap is in seconds, then minutes")
    func mile() throws {
        let board = try LeaderboardSample.board(.fastestMile, [("Jo", 402), ("Sam", 451)])
        #expect(RecordText.headline(board, unit: .pounds) == "49 sec to catch Jo")
        #expect(RecordText.figure(402, .fastestMile, unit: .pounds) == "6:42")
    }

    @Test("a record only the lifter or only a friend has")
    func alone() throws {
        #expect(RecordText.headline(try bench([("Sam", 274)]), unit: .pounds) == "No one else has one yet")
        #expect(RecordText.headline(try bench([("Jo", 274)]), unit: .pounds) == "Jo holds it")
    }

    @Test("over them all, what the lifter holds comes first")
    func all() throws {
        let mine = try bench([("Sam", 274), ("Jo", 267)])
        let theirs = try LeaderboardSample.board(.pullUps, [("Jo", 14), ("Sam", 11)])
        #expect(RecordText.headline([mine, theirs]) == "You hold the bench record")
        #expect(RecordText.headline([mine, mine]) == "You hold 2 records")
        #expect(RecordText.headline([theirs]) == "Jo holds a record")
        #expect(RecordText.headline([]) == "Set the first record")
    }

    @Test("a record just taken says from whom and by how much")
    func taken() throws {
        let board = try bench([("Sam", 276), ("Jo", 274)])
        #expect(RecordText.took(board) == "You took a record from Jo")
        #expect(RecordText.taken(board) == "The bench record is yours")
        #expect(RecordText.takenBy(board, unit: .pounds) == "276 lb, 2 lb more than Jo")
        let mile = try LeaderboardSample.board(.fastestMile, [("Sam", 402), ("Jo", 411)])
        #expect(RecordText.takenBy(mile, unit: .pounds) == "6:42, 9 sec faster than Jo")
    }

    @Test("a tile names the record on one line and says what the figure is beside it")
    func tile() throws {
        let squat = RecordText.tile(try LeaderboardSample.board(.lift, [("Jo", 315)], exerciseID: "back-squat"))
        #expect(squat.name == "Squat")
        #expect(squat.note == "est. max")
        let pullUps = RecordText.tile(try LeaderboardSample.board(.pullUps, [("Jo", 14)]))
        #expect(pullUps.name == "Pull-ups")
        #expect(pullUps.note == "in one set")
        #expect(RecordText.tile(try LeaderboardSample.board(.fastestMile, [("Jo", 402)])).note == nil)
    }
}
