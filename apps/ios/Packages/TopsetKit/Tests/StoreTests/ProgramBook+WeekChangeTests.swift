import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Answering a week's question")
struct ProgramBookWeekChangeTests {
    /// Kept for the whole test: its context crashes once the container is gone.
    private let container: ModelContainer
    private let defaults: UserDefaults
    private var book: ProgramBook { ProgramBook(context: container.mainContext) }

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "week-change-\(UUID().uuidString)"))
    }

    /// The newest week, for a lifter from a demo seed.
    private func week(at date: Date = .now) throws -> WeeklyCheckIn {
        try #require(CheckInBuilder(context: container.mainContext, defaults: defaults).latest(at: date))
    }

    @Test("new maxes come before anything else, go in with one tap, and Undo asks again")
    func maxes() throws {
        DemoSeed.apply("percent", to: container.mainContext, defaults: defaults)
        let week = try week()
        let change = try #require(week.change)
        guard case .maxes = change else {
            Issue.record("asked \(change)")
            return
        }
        #expect(week.advice == nil && week.suggestion == nil)
        #expect(WeekChangeText.today(change) == "Your squat max is up to 325")
        let taken = try #require(book.take(change, from: week, defaults: defaults))
        #expect(taken.text == "Your new maxes are in")
        #expect(book.activeProgram()?.current?.plan.maxLb(of: "back-squat") == 325)
        #expect(try self.week().change == nil)
        book.undo(taken, from: week, defaults: defaults)
        #expect(book.activeProgram()?.current?.plan.maxLb(of: "back-squat") == 315)
        #expect(try self.week().change == change)
    }

    @Test("going back to the number of sets that worked; undone, it is left alone")
    func ownSets() throws {
        let now = Date(timeIntervalSince1970: 1_796_000_000)
        DemoSeed.apply("own-sets", to: container.mainContext, now: now, defaults: defaults)
        let week = try week(at: now)
        let change = try #require(week.change)
        guard case .ownSets(let find) = change else {
            Issue.record("asked \(change)")
            return
        }
        let taken = try #require(book.take(change, from: week, defaults: defaults, at: now))
        #expect(taken.text == "Chest: 12 sets a week from next week")
        // A second yes finds the program already there.
        #expect(book.take(change, from: week, defaults: defaults, at: now) == nil)
        book.undo(taken, from: week, defaults: defaults, at: now)
        let plan = try #require(book.activeProgram()?.current?.plan)
        #expect(OwnSetsFind.sets(.chest, in: plan) == find.planned)
        #expect(try self.week(at: now).change == nil)
    }

    @Test("a lighter week is written for every day of it, and Undo takes them all back and asks again")
    func lighter() throws {
        let now = Date.now
        DemoSeed.apply("own-sets", to: container.mainContext, now: now, defaults: defaults)
        let week = try week(at: now)
        let program = try #require(book.activeProgram())
        let offer = EarlyDeload(
            exerciseIDs: ["back-squat"], names: ["Back Squat"], programID: program.id, week: week.week + 2)
        let taken = try #require(book.take(.lighter(offer), from: week, defaults: defaults, at: now))
        #expect(taken.text == "Next week runs lighter")
        let lighterDays = program.overrides.filter(\.isActive).count
        #expect(lighterDays == program.current?.plan.days.count)
        book.undo(taken, from: week, defaults: defaults, at: now)
        #expect(program.overrides.filter(\.isActive).isEmpty)
        #expect(!defaults.bool(forKey: CheckInBuilder.answeredKey(program.id, week: week.week)))
    }

    @Test("done on its own page: the program has moved on, and the week says so")
    func onItsOwnPage() throws {
        DemoSeed.apply("percent", to: container.mainContext, defaults: defaults)
        let week = try week()
        guard case .maxes(let steps) = try #require(week.change) else { return }
        let version = book.activeProgram()?.current?.number
        #expect(book.taken(.maxes(steps), from: week, since: version, defaults: defaults) == nil)
        book.take(steps)
        let taken = try #require(book.taken(.maxes(steps), from: week, since: version, defaults: defaults))
        #expect(taken.canUndo)
        #expect(try self.week().change == nil)
    }
}
