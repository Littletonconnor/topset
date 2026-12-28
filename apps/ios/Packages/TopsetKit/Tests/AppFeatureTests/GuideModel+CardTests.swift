import DesignSystem
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import AppFeature

@MainActor
@Suite("What the guide keeps of what was tried")
struct GuideModelCardTests {
    /// What the guide told the app.
    private final class Calls {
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

    private func guide(
        ai: String? = nil, hasRace: Bool = true, on page: GuidePage? = .log, tried: Set<GuidePage> = []
    ) async throws -> GuideModel {
        let calls = calls
        return try #require(
            await GuideModel.make(
                GuideModel.Lifter(athlete: athlete, ai: ai, hasRace: hasRace), startingOn: page,
                tried: tried, onLeave: { calls.left += 1 }))
    }

    @Test("Done with something tried ends on the bar, a plate for each thing tried")
    func finishes() async throws {
        let model = try await guide(on: .race, tried: [.log])
        #expect(model.card.done == [true, false, false, false, false])
        model.openSheet()
        model.showsSheet = false
        model.keepTried()
        #expect(model.tried == [.log, .race])
        model.practice.onNext()
        #expect(model.isFinished)
        #expect(calls.left == 0)
    }

    @Test("a practice closed half way goes on at the first thing not tried")
    func resumes() async throws {
        let model = try await guide(on: nil, tried: [.log, .rate])
        #expect(model.page == .weight)
        #expect(model.card.done == [true, true, false, false, false])
    }

    @Test("one that was gone through starts over with an empty bar")
    func startsOver() async throws {
        let model = try await guide(on: nil, tried: [.log, .rate, .weight, .swap, .race])
        #expect(model.page == .log)
        #expect(model.tried.isEmpty)
    }

    @Test("a beginner opens How to do it, and it counts once it's closed too")
    func form() async throws {
        athlete.experience = .new
        let model = try await guide(on: nil)
        #expect(model.page == .form)
        #expect(model.target == .liftMenu)
        model.practice.set(.howToSheet, open: true)
        let reading = model.card.title
        #expect(model.card.isTried)
        #expect(model.target == nil)
        model.practice.set(.howToSheet, open: false)
        #expect(model.card.isTried)
        #expect(model.card.title != reading)
    }

    @Test("with ratings turned off, logging a set leads straight to the next weight")
    func neverRates() async throws {
        Profile(context: container.mainContext).preferences(of: athlete).rpePrompt = .never
        let model = try await guide(on: nil, tried: [.log, .rate])
        #expect(model.pages == [.log, .weight, .swap, .race])
        #expect(model.page == .weight)
        #expect(model.stage.athlete.effort == nil)
    }

    @Test("on the first day the last page is the swap")
    func firstDay() async throws {
        let model = try await guide(hasRace: false, on: .swap)
        #expect(model.card.step == "4 of 4")
        #expect(model.card.next == "Done")
    }
}
