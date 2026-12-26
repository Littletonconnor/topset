import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("A day of cardio in a list")
struct CardioEntryTests {
    private func entry(_ runs: [RunSummary], inTime: Bool = false) -> CardioEntry {
        CardioEntry(RunDay(id: "2026-12-21", outings: runs), inTime: inTime, unit: .mi, now: CardioSamples.now)
    }

    @Test("a run reads its distance over its mile time, a ride over its speed")
    func far() {
        let run = entry([.run("2026-12-21", miles: 4, minutes: 38)])
        #expect(run.when == "Mon, Dec 21")
        #expect(run.detail == "Outdoor run · 38:00" && run.value == "4 mi" && run.under == "9:30 /mi")
        #expect(entry([.piece("stationary-bike", "2026-12-21", minutes: 60, miles: 13)]).under == "13.0 mph")
    }

    @Test("a class reads its time, said once")
    func time() {
        let spin = entry([.piece("spin-bike", "2026-12-21", minutes: 40)])
        #expect(spin.detail == "Spin class" && spin.value == "40 min" && spin.under == nil)
    }

    @Test("among everything a run reads its time over how far it went")
    func amongAll() {
        let run = entry([.run("2026-12-21", miles: 4, minutes: 37)], inTime: true)
        #expect(run.detail == "Outdoor run" && run.value == "37 min" && run.under == "4 mi")
    }

    @Test("two on one day are one row, and a ride and a walk never add up their miles")
    func sameDay() {
        let walks = entry([.walk("2026-12-21", miles: 1), .walk("2026-12-21", miles: 1.5)])
        #expect(walks.detail == "2 walks · 1:00:00" && walks.value == "2.5 mi" && walks.under == "24:00 /mi")
        let mixed = entry(
            [.piece("stationary-bike", "2026-12-21", minutes: 40, miles: 9), .walk("2026-12-21", miles: 1)],
            inTime: true)
        #expect(mixed.value == "1 h 10 min" && mixed.under == nil)
    }
}
