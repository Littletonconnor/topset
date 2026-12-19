import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Sets sheet")
struct SetsSheetTests {
    @Test("the sheet opens on today's style and saves only what that style uses")
    func choice() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let entry = log.add(try #require(Catalog.exercise("leg-extension")), to: log.start(), for: nil)
        log.setScheme(SchemeSettings(.restPause, miniSets: 3, pauseSeconds: 20), on: entry)
        var choice = SetsSheet.Choice(entry)
        #expect(choice.scheme == .restPause)
        #expect(choice.minis == 3)
        #expect(choice.pause == 20)
        choice.scheme = .drop
        let patch = choice.patch
        #expect(patch.scheme == .drop)
        #expect(patch.miniSets == .some(2))
        #expect(patch.pauseSeconds == .some(nil))
        #expect(patch.dropPct == .some(20))
        #expect(patch.backoffPct == .some(nil))
        #expect(SetsSheet.name(of: .myoReps) == "Myo-reps")
    }
}
