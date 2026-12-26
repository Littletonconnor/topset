import Contracts
import Foundation
import Testing

@testable import Home

@MainActor
@Suite("A pinned chart as a row")
struct PinnedNumberTests {
    private func number(_ type: WidgetType, _ data: HomeData) -> PinnedNumber? {
        PinnedNumber.of(BuiltInWidget(type: type), in: data)
    }

    @Test("sets per muscle names the muscle furthest behind and what to aim for")
    func volume() {
        var data = HomeData()
        data.volume = [
            HomeData.Volume(group: "Chest", sets: 8, target: 10), HomeData.Volume(group: "Arms", sets: 6, target: 16),
        ]
        data.volumeBehindFirst = data.volume.reversed()
        data.volumeIsLastWeek = true
        let row = number(.volume, data)
        #expect(row?.title == "Arms 6, aim for 16")
        #expect(row?.detail == "Sets last week")
        #expect(row?.picture == .sets(done: 6, target: 16))
        // Its full card, with every muscle, is behind See all.
        #expect(row?.route == nil)
    }

    @Test("a deload asks for no more sets")
    func deload() {
        var data = HomeData()
        data.volume = [HomeData.Volume(group: "Arms", sets: 6, target: 16)]
        data.volumeBehindFirst = data.volume
        data.isDeload = true
        #expect(number(.volume, data)?.title == "Deload week: fewer sets on purpose")
        #expect(number(.volume, data)?.picture == nil)
    }

    @Test("a goal says how far is left, and fills once it is reached")
    func goal() {
        var data = HomeData()
        data.goals = [
            GoalProgress(id: "g", name: "Deadlift", isBodyweight: false, currentLb: 300, targetLb: 400, reached: false)
        ]
        #expect(number(.goal, data)?.picture == .meter(0.75))
        data.goals = [
            GoalProgress(id: "g", name: "Deadlift", isBodyweight: false, currentLb: 400, targetLb: 400, reached: true)
        ]
        #expect(number(.goal, data)?.picture == .meter(1))
        #expect(number(.goal, data)?.detail == "Reached")
    }

    @Test("a chart pinned before it has a number keeps its row and says what fills it in")
    func empty() {
        #expect(number(.goal, HomeData())?.title == "Goal")
        #expect(number(.bodyweight, HomeData())?.detail == "Log a weigh-in to see it here")
        #expect(number(.week, HomeData()) == nil)
        #expect(number(.calendar, HomeData()) == nil)
    }
}
