import Contracts
import Testing
import Training

@testable import Store

@Suite("A workout lift by lift")
struct TogetherDayTests {
    @Test("lifts keep the lifter's order, then what only a friend did, each once")
    func order() {
        let figure = TogetherDay.Figure(set: "95 × 6", isBest: false)
        let lifts = { (ids: [String]) in ids.map { (exerciseID: $0, figure: figure) } }
        let day = TogetherDay(
            name: "Upper", sides: [],
            done: [(id: "me", lifts: lifts(["bench", "row", "bench"])), (id: "maya", lifts: lifts(["row", "curl"]))])
        #expect(day.lifts.map(\.exerciseID) == ["bench", "row", "curl"])
        #expect(day.lifts.map(\.figures.count) == [1, 2, 1])
    }

    @Test("a friend's set reads as the lifter's own, and nothing is made up for a private one")
    func figures() {
        let shared = FriendLiftRecord(
            exerciseID: "bench", topSet: .init(loadLb: 95, reps: 6, rpe: 8), newBest: true)
        #expect(TogetherDay.Figure(shared, unit: .pounds, effort: .rpe).set == "95 × 6 @ 8")
        #expect(TogetherDay.Figure(.init(exerciseID: "bench", newBest: false)).set == nil)
    }
}
