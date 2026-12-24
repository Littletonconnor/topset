import Contracts
import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("One ride, class or swim in its list")
struct CardioPieceTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func ride(_ daysAgo: Int, miles: Double, minutes: Double? = 40, effort: String? = nil) -> RunSummary {
        let start = now.addingTimeInterval(-Double(daysAgo) * 86_400)
        return RunSummary(
            workoutID: "w\(daysAgo)", exerciseID: "stationary-bike", name: "",
            localDate: LocalDate.string(for: start), startedAt: start, metres: miles * RunUnit.mi.metres,
            seconds: minutes.map { $0 * 60 },
            detail: effort.map {
                RunDetailRecord(avgBpm: 144, maxBpm: 163, elevationGainM: nil, effort: $0, splits: [])
            }, source: nil)
    }

    @Test("a ride reads its distance, time, speed and heart rate")
    func distance() {
        let piece = CardioPiece(ride(1, miles: 9, minutes: 40.25, effort: "moderate"), now: now)
        #expect(piece.detail == "9 mi in 40:15")
        #expect(piece.value == "13.4")
        #expect(piece.unit == "mph")
        #expect(piece.bpm == 144)
    }

    @Test("time alone reads how hard it was, or the app it came from")
    func timeOnly() {
        let hard = CardioPiece(ride(1, miles: 0, minutes: 45, effort: "hard"), now: now)
        #expect(hard.value == "45 min")
        #expect(hard.unit == nil)
        #expect(hard.detail == "Hard")
        var imported = ride(1, miles: 0)
        imported.source = "Peloton"
        #expect(CardioPiece(imported, now: now).detail == "Peloton")
        #expect(CardioPiece(ride(1, miles: 9, minutes: nil), now: now).value == nil)
    }

    @Test("only the fastest is the fastest: not the only one, and a tie stays with the earlier")
    func fastest() {
        let (slow, fast, tie) = (ride(9, miles: 8), ride(5, miles: 9), ride(1, miles: 9))
        #expect(CardioPiece.records(heldBy: fast, among: [fast]).isEmpty)
        let kind = [tie, fast, slow]
        #expect(CardioPiece.records(heldBy: fast, among: kind).map(\.title) == ["Fastest ride"])
        #expect(CardioPiece.records(heldBy: fast, among: kind).map(\.value) == ["13.5 mph"])
        #expect(CardioPiece.records(heldBy: tie, among: kind).isEmpty)
        #expect(CardioPiece.records(heldBy: slow, among: kind).isEmpty)
    }
}
