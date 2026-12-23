import DesignSystem
import Store
import SwiftData
import Testing
import Training

@testable import AppFeature

@MainActor
@Suite("Going through the guide")
struct GuideModelTests {
    /// What the guide told the app.
    private final class Calls {
        var turns: [GuidePage] = []
        var left = 0
    }

    private let container: ModelContainer
    private let athlete: Athlete
    private let calls = Calls()

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        athlete = Profile(context: container.mainContext).create(
            name: "Sam", account: .none, goal: .strength, experience: .intermediate)
    }

    private func guide(ai: String? = nil, replaying: Bool = false, on page: GuidePage = .log) throws -> GuideModel {
        let calls = calls
        return try #require(
            GuideModel(
                GuideModel.Lifter(athlete: athlete, ai: ai, isReplaying: replaying), startingOn: page,
                onTurn: { calls.turns.append($0) }, onLeave: { calls.left += 1 }))
    }

    @Test("logging the set changes the card and takes the ring away")
    func logs() throws {
        let model = try guide()
        #expect(model.card.step == "Practice · 1 of 6")
        #expect(!model.card.isTried)
        #expect(!model.card.hasBack)
        #expect(model.target == .logSet)
        let before = model.card.title
        let set = try #require(model.stage.mainLift?.orderedSets.first)
        WorkoutLog(context: model.stage.container.mainContext).log(set, via: .row, restSeconds: 180)
        #expect(model.card.isTried)
        #expect(model.card.title != before)
        #expect(model.target == nil)
    }

    @Test("Next works without trying anything, all the way to Today")
    func nextToToday() throws {
        let model = try guide()
        for _ in 0..<5 { model.practice.onNext() }
        #expect(calls.turns == [.rate, .weight, .swap, .challenge, .today])
        #expect(calls.left == 0)
    }

    @Test("a page passed without logging has its set logged, so there is one to rate")
    func ratesASet() throws {
        let model = try guide()
        model.practice.onNext()
        let set = try #require(model.stage.mainLift?.orderedSets.first)
        #expect(set.isLogged)
        #expect(set.rpe == nil)
        #expect(model.target == .rateSet)
        set.rpe = 8
        #expect(model.card.isTried)
        #expect(model.target == nil)
    }

    @Test("Back returns to the page before with what was done there")
    func back() throws {
        let model = try guide()
        model.practice.onNext()
        model.practice.onBack()
        #expect(model.page == .log)
        #expect(model.card.isTried)
    }

    @Test("Skip leaves from any page, and Close is its name from You")
    func leaves() throws {
        let first = try guide(on: .swap)
        #expect(first.page == .swap)
        #expect(first.card.leave == "Skip")
        first.practice.onLeave()
        #expect(calls.left == 1)
        #expect(try guide(replaying: true).card.leave == "Close")
    }

    @Test("opened again from You, the last page's Done closes it")
    func replayEnds() throws {
        let model = try guide(replaying: true, on: .challenge)
        #expect(model.card.next == "Done")
        model.practice.onNext()
        #expect(calls.left == 1)
        #expect(calls.turns.isEmpty)
    }

    @Test("a saved page this lifter no longer has opens the first one")
    func unknownPage() throws {
        #expect(try guide(on: .draft).page == .log)
    }

    @Test("a draft's card is named after the AI, and closing the draft without an answer says it waits")
    func draft() throws {
        let model = try guide(ai: "Claude", on: .draft)
        #expect(model.card.title.contains("Claude"))
        #expect(model.target == .accept)
        model.openSheet()
        #expect(model.target == .accept)
        model.showsSheet = false
        #expect(model.target == nil)
        #expect(model.stage.isDraftOpen)
    }

    @Test("a sheet opens on the pages that have one, and nowhere else")
    func sheets() throws {
        let model = try guide()
        model.openSheet()
        #expect(!model.showsSheet)
        let friends = try guide(on: .challenge)
        friends.openSheet()
        #expect(friends.showsSheet)
    }
}
