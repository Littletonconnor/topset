import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Early deload")
struct EarlyDeloadTests {
    let container: ModelContainer
    let log: WorkoutLog
    let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        book = ProgramBook(context: container.mainContext)
    }

    /// Four sessions of the same sets, the last today: three with no e1RM gain is a stall.
    func stall(_ id: String, loadLb: Double) throws {
        let exercise = try #require(Catalog.exercise(id))
        for daysAgo in [9, 6, 3, 0] {
            let date = Date.now.addingTimeInterval(-Double(daysAgo) * 86_400)
            let workout = log.start(at: date)
            let entry = log.add(exercise, to: workout, for: nil)
            for set in entry.orderedSets where set.type != .warmup {
                log.update(set, loadLb: loadLb, reps: 5)
                log.log(set, via: .row, restSeconds: 0, at: date)
                log.rate(set, rpe: 8)
            }
            _ = log.finish(workout, at: date)
        }
    }

    @Test("one stalled lift offers nothing; a second this week offers a lighter week")
    func twoStalls() throws {
        try stall("back-squat", loadLb: 225)
        #expect(log.earlyDeload() == nil)
        try stall("barbell-bench-press", loadLb: 185)
        let offer = try #require(log.earlyDeload())
        #expect(Set(offer.exerciseIDs) == ["back-squat", "barbell-bench-press"])
        #expect(offer.week == nil)
        #expect(offer.headline.hasSuffix("stalled this week."))
        let lighter = try #require(offer.lighterLb)
        #expect(offer.detail.contains("\(offer.names[0]) at about \(loadLabel(lighter))"))
        #expect(!offer.detail.contains("%"))
    }

    @Test("the lighter weight it names is one the lifter's own plates make")
    func ownPlates() throws {
        let gym = try #require(Profile(context: container.mainContext).create(name: "Sam", account: .none).defaultGym)
        gym.barLb = 40
        gym.platesLb = [45, 25, 10]
        try stall("back-squat", loadLb: 240)
        try stall("barbell-bench-press", loadLb: 240)
        let lighter = try #require(log.earlyDeload()?.lighterLb)
        #expect(lighter.truncatingRemainder(dividingBy: 10) == 0)
    }

    @Test("Not now puts the offer away")
    func notNow() throws {
        try stall("back-squat", loadLb: 225)
        try stall("barbell-bench-press", loadLb: 185)
        let offer = try #require(log.earlyDeload())
        log.answer(offer)
        #expect(log.earlyDeload() == nil)
    }

    @Test("on a program, taking it halves next week's sets and takes 10% off, one undoable day at a time")
    func take() throws {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        try stall("back-squat", loadLb: 225)
        try stall("barbell-bench-press", loadLb: 185)
        let offer = try #require(log.earlyDeload())
        #expect(offer.programID == program.id)
        #expect(offer.week == 2)
        let written = book.takeDeload(offer)
        #expect(written.count == program.current?.plan.days.count)
        let changes = try #require(written.first?.changes)
        #expect(changes.contains(.scaleLoad(slotKey: nil, pct: -10)))
        #expect(changes.contains { if case .changeSets(_, -1) = $0 { true } else { false } })
        #expect(written.allSatisfy { $0.week == 2 })
        #expect(log.earlyDeload() == nil)
    }

    @Test("a program with a deload next week offers none")
    func plannedDeload() throws {
        var plan = ProgramBookTests.plan
        plan.deload = PlanDeload(weeks: [2])
        _ = book.start(plan, startOn: ProgramBookTests.thisMonday)
        try stall("back-squat", loadLb: 225)
        try stall("barbell-bench-press", loadLb: 185)
        #expect(log.earlyDeload() == nil)
    }
}
