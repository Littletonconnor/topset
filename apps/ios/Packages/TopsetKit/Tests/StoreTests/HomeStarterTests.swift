import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("Home starter")
struct HomeStarterTests {
    @Test("stage comes from the log and what the lifter said in setup")
    func stages() {
        #expect(HomeStarter.stage(experience: .advanced, workouts: 5) == .beginner)
        #expect(HomeStarter.stage(experience: .intermediate, workouts: 40) == .building)
        #expect(HomeStarter.stage(experience: .advanced, workouts: 36) == .advanced)
        #expect(HomeStarter.stage(experience: .new, workouts: 80) == .beginner)
    }

    @Test("a new lifter with nothing logged gets nothing yet: Today alone")
    func empty() {
        #expect(HomeStarter.next(after: [], stage: .beginner, facts: .init()) == nil)
    }

    @Test("a beginner with no program gets Calendar, then a small Strength, never This week beside it")
    func beginnerGrowth() throws {
        var facts = HomeStarter.Facts()
        facts.workouts = 1
        facts.mainLift = "back-squat"
        let first = try #require(HomeStarter.next(after: [], stage: .beginner, facts: facts))
        #expect(HomeStarter.widgetTypes(first) == [.calendar])
        #expect(first.size == .medium)
        let second = try #require(HomeStarter.next(after: [first], stage: .beginner, facts: facts))
        #expect(HomeStarter.widgetTypes(second) == [.strength])
        #expect(second.size == .small)
    }

    @Test("with a program, This week comes instead of Calendar: they draw the same week")
    func weekOrCalendar() {
        var facts = HomeStarter.Facts()
        facts.workouts = 2
        facts.hasProgram = true
        facts.mainLift = "back-squat"
        let items = HomeStarter.firstItems(stage: .beginner, facts: facts)
        #expect(items.flatMap(HomeStarter.widgetTypes) == [.week, .strength])
    }

    @Test("an untouched Home drops the Calendar added beside This week")
    func tidy() {
        let week = HomeItemRecord.widget(id: "w", size: .small, widget: .init(type: .week))
        let calendar = HomeItemRecord.widget(id: "c", size: .medium, widget: .init(type: .calendar))
        #expect(HomeStarter.tidy([week, calendar]) == [week])
        #expect(HomeStarter.tidy([calendar]) == [calendar])
    }

    @Test("an early Home outlines what is still to come, never what it already shows")
    func upcoming() {
        let none = HomeStarter.upcoming(after: [], facts: .init(), limit: 2)
        #expect(none == [.calendar, .strength])
        var facts = HomeStarter.Facts()
        facts.workouts = 2
        facts.hasProgram = true
        facts.mainLift = "back-squat"
        let items = HomeStarter.firstItems(stage: .beginner, facts: facts)
        #expect(HomeStarter.upcoming(after: items, facts: facts, limit: 1) == [.records])
        #expect(HomeStarter.upcoming(after: items, facts: facts, limit: 0).isEmpty)
    }

    @Test("an AI's first finding puts the AI stack on top before any widget")
    func aiStackFirst() throws {
        var facts = HomeStarter.Facts()
        facts.workouts = 3
        facts.hasInsights = true
        let item = try #require(HomeStarter.next(after: [], stage: .building, facts: facts))
        #expect(item == .aiStack(id: "ai", size: .medium))
    }

    @Test("Strength carries the lift it draws")
    func strengthLift() throws {
        var facts = HomeStarter.Facts()
        facts.workouts = 20
        facts.mainLift = "deadlift"
        let week = HomeItemRecord.widget(id: "w", size: .small, widget: .init(type: .week))
        let item = try #require(HomeStarter.next(after: [week], stage: .building, facts: facts))
        #expect(item.size == .medium)
        if case .widget(_, _, let widget) = item {
            #expect(widget == BuiltInWidget(type: .strength, exerciseID: "deadlift"))
        } else {
            Issue.record("expected a widget")
        }
    }

    @Test("a new Home starts with its stage's widgets that have something to show")
    func firstItems() {
        var facts = HomeStarter.Facts()
        facts.workouts = 14
        facts.mainLift = "bench-press"
        facts.hasInsights = true
        let items = HomeStarter.firstItems(stage: .building, facts: facts)
        #expect(items.first == .aiStack(id: "ai", size: .medium))
        #expect(items.dropFirst().flatMap(HomeStarter.widgetTypes) == [.calendar, .strength])
    }
}
