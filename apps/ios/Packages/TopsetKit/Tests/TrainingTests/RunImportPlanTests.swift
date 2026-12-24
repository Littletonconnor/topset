import Foundation
import Testing

@testable import Training

@Suite("Which runs an import brings in")
struct RunImportPlanTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func run(_ offset: Double = 0, metres: Double = 5000, detail: Int = 0, replaceable: Bool = true) -> RunRecording {
        RunRecording(start: start.addingTimeInterval(offset), metres: metres, detail: detail, replaceable: replaceable)
    }

    @Test("a new outing comes in")
    func newOuting() {
        let plan = RunMatch.plan(fresh: [run(4000)], here: [run()], limit: 20)
        #expect(plan == RunImportPlan(save: [0], replace: []))
    }

    @Test("two apps in one batch: the one with splits and heart rate comes in")
    func richestInBatch() {
        let plan = RunMatch.plan(fresh: [run(detail: 0), run(30, metres: 5100, detail: 6)], here: [], limit: 20)
        #expect(plan == RunImportPlan(save: [1], replace: []))
    }

    @Test("a richer recording arriving later replaces the poorer one from another app")
    func richerLater() {
        let plan = RunMatch.plan(fresh: [run(45, detail: 6)], here: [run(detail: 1)], limit: 20)
        #expect(plan == RunImportPlan(save: [0], replace: [0]))
    }

    @Test("a poorer or equal recording arriving later is left out")
    func poorerLater() {
        let plan = RunMatch.plan(fresh: [run(45, detail: 1), run(60, detail: 3)], here: [run(detail: 3)], limit: 20)
        #expect(plan == RunImportPlan(save: [], replace: []))
    }

    @Test("a run tracked in Topset is never replaced")
    func ownRunStays() {
        let plan = RunMatch.plan(fresh: [run(20, detail: 9)], here: [run(detail: 0, replaceable: false)], limit: 20)
        #expect(plan == RunImportPlan(save: [], replace: []))
    }

    @Test("at most a batch a pass, richest first")
    func limit() {
        let fresh = [run(0, detail: 1), run(4000, detail: 5), run(8000, detail: 3)]
        #expect(RunMatch.plan(fresh: fresh, here: [], limit: 2) == RunImportPlan(save: [1, 2], replace: []))
    }

    @Test("a stretch of a run with heart rate never takes the place of the whole run")
    func wholeRunStays() {
        let whole = RunRecording(start: start, metres: 10_000, seconds: 3600, detail: 1, replaceable: true)
        let part = RunRecording(
            start: start.addingTimeInterval(600), metres: 2500, seconds: 900, detail: 3, replaceable: true)
        #expect(RunMatch.plan(fresh: [part], here: [whole], limit: 20) == RunImportPlan())
        #expect(RunMatch.plan(fresh: [part, whole], here: [], limit: 20) == RunImportPlan(save: [1], replace: []))
    }
}
