import DesignSystem
import Foundation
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

    private func guide(ai: String? = nil, replaying: Bool = false, on page: GuidePage = .log)
        async throws -> GuideModel
    {
        let calls = calls
        return try #require(
            await GuideModel.make(
                GuideModel.Lifter(athlete: athlete, ai: ai, isReplaying: replaying), startingOn: page,
                onTurn: { calls.turns.append($0) }, onLeave: { calls.left += 1 }))
    }

    @Test("a page turns with the tap, before its practice is made, and stays within the tap budget")
    func fastNext() async throws {
        let limit = try Self.budget("guide_page_turn")
        let clock = ContinuousClock()
        var fastest: Duration = .seconds(1)
        for _ in 0..<5 {
            let model = try await guide(on: .rate)
            fastest = min(fastest, clock.measure { model.practice.onNext() })
            #expect(model.page == .weight)
            #expect(model.card.step == "Practice · 3 of 6")
            #expect(!model.isReady)
            #expect(model.target == nil)
            await model.opening?.value
            #expect(model.isReady)
            #expect(model.target == .nextTime)
        }
        #expect(fastest < .milliseconds(limit), "guide_page_turn took \(fastest), budget \(limit) ms")
    }

    @Test("two quick taps land on the second page's practice")
    func twoFastNexts() async throws {
        let model = try await guide(on: .rate)
        model.practice.onNext()
        model.practice.onNext()
        await model.opening?.value
        #expect(model.page == .swap)
        #expect(model.isReady)
        #expect(model.target == .liftMenu)
    }

    @Test("once every practice is made, a page is ready as it turns")
    func prepared() async throws {
        let model = try await guide()
        await model.prepareRest()
        for _ in 0..<4 {
            model.practice.onNext()
            #expect(model.isReady)
        }
        #expect(model.page == .race)
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/WorkoutLogTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }

    @Test("logging the set changes the card and takes the ring away")
    func logs() async throws {
        let model = try await guide()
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
    func nextToToday() async throws {
        let model = try await guide()
        for _ in 0..<5 { model.practice.onNext() }
        #expect(calls.turns == [.rate, .weight, .swap, .race, .today])
        #expect(calls.left == 0)
    }

    @Test("a page passed without logging has its set logged, so there is one to rate")
    func ratesASet() async throws {
        let model = try await guide()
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
    func back() async throws {
        let model = try await guide()
        model.practice.onNext()
        model.practice.onBack()
        #expect(model.page == .log)
        #expect(model.card.isTried)
    }

    @Test("Skip leaves from any page, and Close is its name from You")
    func leaves() async throws {
        let first = try await guide(on: .swap)
        #expect(first.page == .swap)
        #expect(first.card.leave == "Skip")
        first.practice.onLeave()
        #expect(calls.left == 1)
        #expect(try await guide(replaying: true).card.leave == "Close")
    }

    @Test("opened again from You, the last page's Done closes it")
    func replayEnds() async throws {
        let model = try await guide(replaying: true, on: .race)
        #expect(model.card.next == "Done")
        model.practice.onNext()
        #expect(calls.left == 1)
        #expect(calls.turns.isEmpty)
    }

    @Test("a saved page this lifter no longer has opens the first one")
    func unknownPage() async throws {
        #expect(try await guide(on: .draft).page == .log)
    }

    @Test("a draft's card is named after the AI, and closing the draft without an answer says it waits")
    func draft() async throws {
        let model = try await guide(ai: "Claude", on: .draft)
        #expect(model.card.title.contains("Claude"))
        #expect(model.target == .accept)
        model.openSheet()
        #expect(model.target == .accept)
        model.showsSheet = false
        #expect(model.target == nil)
        #expect(model.stage.isDraftOpen)
    }

    @Test("a sheet opens on the pages that have one, and nowhere else")
    func sheets() async throws {
        let model = try await guide()
        model.openSheet()
        #expect(!model.showsSheet)
        let friends = try await guide(on: .race)
        friends.openSheet()
        #expect(friends.showsSheet)
    }
}

extension GuideModelTests {
    @Test("racing on distance is picked, then sent, and closing the sheet says how to invite friends")
    func races() async throws {
        let model = try await guide(on: .race)
        model.openSheet()
        #expect(model.target == .race)
        model.practice.set(.racePicked, open: true)
        #expect(model.target == .sendRace)
        #expect(!model.card.isTried)
        model.showsSheet = false
        #expect(model.target == nil)
        #expect(model.card.isTried)
    }
}
