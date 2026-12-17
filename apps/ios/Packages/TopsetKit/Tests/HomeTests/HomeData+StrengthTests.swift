import Contracts
import Foundation
import Testing

@testable import Home

@MainActor
@Suite("Est. max card lifts")
struct HomeDataStrengthTests {
    private func data(_ ids: [String]) -> HomeData {
        var data = HomeData()
        for id in ids {
            data.lifts[id] = HomeData.Lift(
                exerciseID: id, name: id, e1rmLb: 200, changeLb: nil, points: [200], asOf: .now)
        }
        data.liftRanking = ids
        return data
    }

    @Test("with none chosen the card shows the three most-trained lifts")
    func defaults() {
        let home = data(["back-squat", "deadlift", "barbell-bench-press", "overhead-press"])
        #expect(
            home.strengthLifts(BuiltInWidget(type: .strength)).map(\.exerciseID)
                == ["back-squat", "deadlift", "barbell-bench-press"])
    }

    @Test("the old one-lift field is ignored: it was set for the lifter, never chosen")
    func ignoresOldLift() {
        let home = data(["back-squat", "deadlift"])
        let widget = BuiltInWidget(type: .strength, exerciseID: "back-squat")
        #expect(home.strengthLifts(widget).map(\.exerciseID) == ["back-squat", "deadlift"])
    }

    @Test("chosen lifts show in the order chosen, skipping one with no est. max")
    func chosen() {
        let home = data(["back-squat", "deadlift", "overhead-press"])
        let widget = BuiltInWidget(type: .strength, exerciseIDs: ["overhead-press", "front-squat", "back-squat"])
        #expect(home.strengthLifts(widget).map(\.exerciseID) == ["overhead-press", "back-squat"])
    }

    @Test("a pinned card's lifts are the ones Highlights skips")
    func pinned() {
        let home = data(["back-squat", "deadlift"])
        let items: [HomeItemRecord] = [
            .widget(id: "s", size: .medium, widget: BuiltInWidget(type: .strength, exerciseIDs: ["deadlift"])),
            .widget(id: "w", size: .small, widget: BuiltInWidget(type: .records)),
        ]
        #expect(home.pinnedLifts(items) == ["deadlift"])
        #expect(home.pinnedLifts([]).isEmpty)
    }
}
