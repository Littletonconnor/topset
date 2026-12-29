import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Your own number of sets")
struct OwnSetsFindTests {
    private static let now = Date(timeIntervalSince1970: 1_796_000_000)
    /// Kept for the whole test: its context crashes once the container is gone.
    private let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    /// The own-sets lifter: 8, 12 then 16 chest sets a week, the bench climbing fastest on 12.
    private func seed() throws -> (context: ModelContext, defaults: UserDefaults) {
        let context = container.mainContext
        let defaults = try #require(UserDefaults(suiteName: "own-sets-\(UUID().uuidString)"))
        DemoSeed.apply("own-sets", to: context, now: Self.now, defaults: defaults)
        return (context, defaults)
    }

    private func due(_ context: ModelContext, _ defaults: UserDefaults, at date: Date = now) -> OwnSetsFind? {
        OwnSetsReader(context: context, defaults: defaults).due(at: date)
    }

    @Test("chest did best on 12 sets, and the program is on 16")
    func found() throws {
        let (context, defaults) = try seed()
        let find = try #require(due(context, defaults))
        #expect(find.group == .chest)
        #expect(find.verdict == .best)
        #expect(find.own.exerciseID == "barbell-bench-press")
        #expect(find.shown.map(\.sets) == [8, 12, 16])
        #expect(find.best.sets == 12)
        #expect(find.planned == 16)
        #expect(OwnSetsText.headline(find) == "12 sets a week works best")
        #expect(OwnSetsText.detail(find) == "You’re on 16 a week now")
        #expect(OwnSetsText.lead(find) == "Going back to 12 saves you about 13 minutes a week.")
        #expect(find.shown.map { OwnSetsText.gain($0, unit: .pounds) }[1] == "+7 lb")
        #expect(CheckInBuilder(context: context, defaults: defaults).due(at: Self.now)?.advice == nil)
    }

    @Test("going back takes the sets out from next week, says so, and Undo puts them back")
    func goBack() throws {
        let (context, defaults) = try seed()
        let book = ProgramBook(context: context)
        let program = try #require(book.activeProgram())
        let find = try #require(due(context, defaults))
        #expect(book.goBack(to: find, defaults: defaults, at: Self.now))
        #expect(try OwnSetsFind.sets(.chest, in: #require(program.current).plan) == 12)
        #expect(due(context, defaults) == nil)
        let taken = try #require(book.ownSetsTaken(in: program, defaults: defaults, at: Self.now))
        #expect(OwnSetsText.done(taken).title == "12 chest sets a week")
        // Old news once the change has started.
        #expect(book.ownSetsTaken(in: program, defaults: defaults, at: Self.now.addingTimeInterval(8 * 86_400)) == nil)
        book.undo(taken, defaults: defaults, at: Self.now)
        #expect(try OwnSetsFind.sets(.chest, in: #require(program.current).plan) == 16)
        #expect(book.ownSetsTaken(in: program, defaults: defaults, at: Self.now) == nil)
        // Undone is an answer: Today doesn't ask again the same day.
        #expect(due(context, defaults) == nil)
    }

    @Test("a number of the lifter's own is the change made, without calling it their best")
    func picked() throws {
        let (context, defaults) = try seed()
        let book = ProgramBook(context: context)
        let program = try #require(book.activeProgram())
        let find = try #require(due(context, defaults))
        #expect(book.pick(-2, inPlaceOf: find, defaults: defaults, at: Self.now))
        #expect(try OwnSetsFind.sets(.chest, in: #require(program.current).plan) == 14)
        let taken = try #require(book.ownSetsTaken(in: program, defaults: defaults, at: Self.now))
        #expect(OwnSetsText.done(taken) == ("14 chest sets a week", "From next week"))
        #expect(due(context, defaults) == nil)
    }

    @Test("a number read before the program changed no longer fits it")
    func outdated() throws {
        let (context, defaults) = try seed()
        let book = ProgramBook(context: context)
        let program = try #require(book.activeProgram())
        let find = try #require(due(context, defaults))
        book.changeSets(.chest, by: -2, in: program, at: Self.now)
        #expect(!book.goBack(to: find, defaults: defaults, at: Self.now))
    }

    @Test("not now leaves the muscle alone, and so does losing weight on purpose")
    func quiet() throws {
        let (context, defaults) = try seed()
        let find = try #require(due(context, defaults))
        WeightGoal(.lose, startLb: 180, advanced: false, at: Self.now).save(defaults)
        #expect(due(context, defaults) == nil)
        WeightGoal.end(defaults)
        #expect(due(context, defaults) == find)
        ProgramBook(context: context).turnDown(find, defaults: defaults, at: Self.now)
        #expect(due(context, defaults) == nil)
    }

    @Test("three weeks of one number say nothing")
    func newLifter() throws {
        let context = container.mainContext
        let defaults = try #require(UserDefaults(suiteName: "own-sets-\(UUID().uuidString)"))
        DemoSeed.apply("week3", to: context, now: Self.now, defaults: defaults)
        #expect(due(context, defaults) == nil)
    }

    @Test("the sheet says what the best number and the one now did, and nothing on the rest")
    func notes() throws {
        let (context, defaults) = try seed()
        let own = try #require(due(context, defaults)).own
        let band = Bounds(min: 10, max: 20)
        let note = { (sets: Double) in OwnSetsText.note(on: sets, planned: 16, own: own, band: band) }
        #expect(note(12) == "Your best: +7 lb a month")
        #expect(note(14) == nil)
        #expect(note(16)?.hasPrefix("Now: +") == true)
    }
}
