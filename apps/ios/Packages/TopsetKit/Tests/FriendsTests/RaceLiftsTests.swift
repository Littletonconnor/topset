import Store
import Testing

@testable import Contracts
@testable import Friends

@Suite("The lifts Raise the bar can be on")
struct RaceLiftsTests {
    private let maya = page(["back-squat"], trained: ["leg-press", "deadlift"])
    private let jo = page([], trained: ["deadlift"])

    private static func page(_ lifts: [String], trained: [String]) -> FriendPageRecord {
        FriendPageRecord(
            friend: FriendRecord(athleteID: "maya", displayName: "Maya", me: false),
            lifts: lifts.map { SharedLiftRecord(exerciseID: $0, mine: "novice", theirs: "novice") },
            trained: trained.map { TrainedLiftRecord(exerciseID: $0) }, workouts: [])
    }

    @Test("what everyone trains comes first, then the lifter's own, each once")
    func order() {
        let own = ["barbell-row", "deadlift", "back-squat"]
        let one = RaceLifts(trained: own, friends: [("Maya", maya)])
        #expect(one.shared.map(\.id) == ["deadlift", "back-squat"] && one.yours == ["barbell-row"])
        #expect(one.shared.map { $0.line != nil } == [false, true])
        #expect(one.others.count == RaceLifts.all.count - 3 && !one.others.contains { $0.id == "deadlift" })
        let several = RaceLifts(trained: own, friends: [("Maya", maya), ("Jo", jo)])
        #expect(several.shared == [RaceLifts.Shared(id: "deadlift")])
        #expect(several.yours == ["barbell-row", "back-squat"])
    }

    @Test("a friend with nothing to share, or a page not read yet, still leaves every lift to pick")
    func unread() {
        let lifts = RaceLifts(trained: ["barbell-row"], friends: [("Maya", nil)])
        #expect(lifts.shared.isEmpty && lifts.yours == ["barbell-row"])
        #expect(RaceLifts.all.count > 500 && RaceLifts.all.contains { $0.id == "dumbbell-curl" })
    }

    @Test("only lifts done for weight and reps, and never one of the lifter's own making")
    func weighted() {
        let lifts = RaceLifts(trained: ["plank", "exr_mine", "deadlift"], friends: [])
        #expect(lifts.shared.isEmpty && lifts.yours == ["deadlift"])
    }

    @Test("a new one always opens on a lift: the one asked for, a shared one, the lifter's last, or bench")
    func first() {
        let lifts = RaceLifts(trained: ["barbell-row", "deadlift"], friends: [("Jo", jo)])
        #expect(lifts.first(wanted: "front-squat") == "front-squat")
        #expect(lifts.first(wanted: "plank") == "deadlift")
        #expect(RaceLifts(trained: ["barbell-row"], friends: [("Jo", jo)]).first(wanted: nil) == "barbell-row")
        #expect(RaceLifts().first(wanted: nil) == "barbell-bench-press")
    }
}
