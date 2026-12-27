import Contracts
import DesignSystem
import Foundation
import Testing

@testable import Home
@testable import Store

@MainActor
@Suite("Your progress")
struct ProgressItemTests {
    private func news(_ id: String) -> HomeHighlight {
        HomeHighlight(
            id: id, label: id, figure: .init("1"), detail: nil, picture: .lift("back-squat"), route: .history)
    }

    private func pinned(_ types: [WidgetType]) -> [ProgressItem] {
        let items = types.map { HomeItemRecord.widget(id: $0.rawValue, size: .small, widget: BuiltInWidget(type: $0)) }
        return ProgressItem.pinned(items, insights: [:])
    }

    @Test("Today shows three cards at most, the news before the pinned charts")
    func three() {
        let numbers = pinned([.goal])
        let quiet = ProgressItem.today(findings: [], news: [news("a")], pinned: numbers)
        #expect(quiet.map(\.id) == ["a", "pinned-goal"])
        let busy = ProgressItem.today(findings: [], news: ["a", "b", "c", "d"].map(news), pinned: numbers)
        #expect(busy.map(\.id) == ["a", "b", "c"])
        #expect(ProgressItem.changes(findings: [], news: ["a", "b", "c", "d"].map(news)).count == 4)
    }

    @Test("the pinned charts keep the lifter's order and leave out what the week strip draws")
    func order() {
        #expect(pinned([.goal, .week, .volume, .calendar]).map(\.id) == ["pinned-goal", "pinned-volume"])
    }

    @Test("a finding stands second, between two pictures, and first with no news")
    func finding() throws {
        let finding = HomeInsight(try FindingCardTests.record(series: []))
        let busy = ProgressItem.today(findings: [finding], news: ["a", "b", "c"].map(news), pinned: [])
        #expect(busy.map(\.id) == ["a", finding.id, "b"])
        #expect(ProgressItem.today(findings: [finding], news: [], pinned: []).map(\.id) == [finding.id])
    }

    @Test("a number the news already gives isn't said twice")
    func once() {
        let month = news(HomeHighlight.monthChallengeID)
        let numbers = pinned([.records, .consistency])
        let both = ProgressItem.today(findings: [], news: [news("record-bench"), month], pinned: numbers)
        #expect(both.map(\.id) == ["record-bench", month.id])
        let one = ProgressItem.today(findings: [], news: [month], pinned: numbers)
        #expect(one.map(\.id) == [month.id, "pinned-records"])
    }

    @Test("a stack gives each of its charts a card")
    func stack() {
        let stack = HomeItemRecord.stack(
            id: "stack", size: .medium, widgets: [BuiltInWidget(type: .goal), BuiltInWidget(type: .bodyweight)])
        let rows = ProgressItem.pinned([stack], insights: [:])
        #expect(rows.map(\.id) == ["pinned-goal", "pinned-bodyweight"])
    }
}
