import Contracts
import Testing
import Training

@testable import Store

@Suite("Home starter")
struct HomeStarterTests {
    private func types(_ items: [HomeItemRecord]) -> [WidgetType] {
        items.compactMap { if case .widget(_, let type) = $0 { type } else { nil } }
    }

    private var trained: HomeStarter.Facts {
        var facts = HomeStarter.Facts()
        facts.daysTraining = 60
        facts.records = 1
        facts.sleepNights = 7
        facts.hasProgram = true
        facts.goals = 1
        return facts
    }

    @Test("a new lifter with nothing logged gets nothing yet: Today alone")
    func empty() {
        #expect(HomeStarter.grown([], experience: .new, workouts: 0, facts: .init()).isEmpty)
    }

    @Test("a chart is added once it has something to show, after the ones already there and only once")
    func grows() {
        var facts = HomeStarter.Facts()
        facts.records = 1
        let first = HomeStarter.grown([], experience: .new, workouts: 3, facts: facts)
        #expect(types(first) == [.records])
        let next = HomeStarter.grown(first, experience: .new, workouts: 40, facts: trained)
        #expect(next.first == first.first)
        #expect(types(next) == [.records, .volume, .recovery])
        #expect(HomeStarter.grown(next, experience: .new, workouts: 40, facts: trained) == next)
    }

    @Test("an advanced lifter with enough workouts reads sets per muscle first")
    func advanced() {
        let few = HomeStarter.grown([], experience: .advanced, workouts: 35, facts: trained)
        #expect(types(few) == [.records, .volume, .recovery])
        let many = HomeStarter.grown([], experience: .advanced, workouts: 36, facts: trained)
        #expect(types(many) == [.volume, .records, .recovery])
    }
}
