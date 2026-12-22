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

    @Test("a beginner with no program gets Calendar, never This week beside it")
    func beginnerGrowth() throws {
        var facts = HomeStarter.Facts()
        facts.workouts = 1
        let first = try #require(HomeStarter.next(after: [], stage: .beginner, facts: facts))
        #expect(HomeStarter.widgetTypes(first) == [.calendar])
        #expect(first.size == .medium)
        #expect(HomeStarter.next(after: [first], stage: .beginner, facts: facts) == nil)
    }

    @Test("with a program, This week comes instead of Calendar: they draw the same week")
    func weekOrCalendar() {
        var facts = HomeStarter.Facts()
        facts.workouts = 2
        facts.hasProgram = true
        let items = HomeStarter.firstItems(stage: .beginner, facts: facts)
        #expect(items.flatMap(HomeStarter.widgetTypes) == [.week])
    }

    @Test("an untouched Home drops the Calendar added beside This week")
    func tidy() {
        let week = HomeItemRecord.widget(id: "w", size: .small, widget: .init(type: .week))
        let calendar = HomeItemRecord.widget(id: "c", size: .medium, widget: .init(type: .calendar))
        #expect(HomeStarter.tidy([week, calendar]) == [week])
        #expect(HomeStarter.tidy([calendar]) == [calendar])
    }

    @Test("the Program card is the lifter's to add: Topset never adds it, and an untouched Home drops it")
    func programCard() {
        var facts = HomeStarter.Facts()
        facts.workouts = 60
        facts.hasProgram = true
        let week = HomeItemRecord.widget(id: "w", size: .small, widget: .init(type: .week))
        let program = HomeItemRecord.widget(id: "p", size: .small, widget: .init(type: .program))
        #expect(HomeStarter.next(after: [week], stage: .advanced, facts: facts) == nil)
        #expect(HomeStarter.isEligible(.program, facts))
        #expect(HomeStarter.tidy([week, program]) == [week])
    }

    @Test("an AI's first finding puts the AI stack on top before any widget")
    func aiStackFirst() throws {
        var facts = HomeStarter.Facts()
        facts.workouts = 3
        facts.hasInsights = true
        let item = try #require(HomeStarter.next(after: [], stage: .building, facts: facts))
        #expect(item == .aiStack(id: "ai", size: .medium))
    }

    @Test("Home never adds the retired Est. max card, and drops one an older layout holds")
    func strengthRetired() {
        var facts = HomeStarter.Facts()
        facts.workouts = 20
        let week = HomeItemRecord.widget(id: "w", size: .small, widget: .init(type: .week))
        #expect(HomeStarter.next(after: [week], stage: .building, facts: facts) == nil)
        #expect(!HomeStarter.isEligible(.strength, facts))
        let strength = HomeItemRecord.widget(id: "s", size: .medium, widget: .init(type: .strength))
        let pair = HomeItemRecord.stack(
            id: "p", size: .medium, widgets: [.init(type: .strength), .init(type: .volume)])
        let trio = HomeItemRecord.stack(
            id: "t", size: .medium, widgets: [.init(type: .strength), .init(type: .volume), .init(type: .records)])
        #expect(
            HomeStarter.withoutRetired([week, strength, pair, trio]) == [
                week, .widget(id: "p", size: .medium, widget: .init(type: .volume)),
                .stack(id: "t", size: .medium, widgets: [.init(type: .volume), .init(type: .records)]),
            ])
    }

    @Test("a new Home starts with its stage's widgets that have something to show")
    func firstItems() {
        var facts = HomeStarter.Facts()
        facts.workouts = 14
        facts.hasInsights = true
        let items = HomeStarter.firstItems(stage: .building, facts: facts)
        #expect(items.first == .aiStack(id: "ai", size: .medium))
        #expect(items.dropFirst().flatMap(HomeStarter.widgetTypes) == [.calendar])
    }
}
