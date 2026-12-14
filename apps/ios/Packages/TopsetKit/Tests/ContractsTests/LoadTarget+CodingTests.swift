import Foundation
import Testing

@testable import Contracts

@Suite("Load target coding")
struct LoadTargetCodingTests {
    private func decode(_ json: String) throws -> LoadTarget {
        try WireFormat.decoder().decode(LoadTarget.self, from: Data(json.utf8))
    }

    @Test("a hold, a carry and an assisted lift read as the schema writes them")
    func decodesMeasuredTargets() throws {
        #expect(try decode(#"{"kind":"time","seconds":30}"#) == .time(seconds: 30))
        #expect(
            try decode(#"{"kind":"time","seconds":30,"max_seconds":60,"load_lb":25}"#)
                == .time(seconds: 30, maxSeconds: 60, loadLb: 25))
        #expect(
            try decode(#"{"kind":"distance","meters":36.576,"max_meters":54.864,"load_lb":70,"seconds":null}"#)
                == .distance(meters: 36.576, maxMeters: 54.864, loadLb: 70))
        #expect(try decode(#"{"kind":"assisted","assist_lb":40}"#) == .assisted(assistLb: 40))
    }

    @Test(
        "every target round-trips through the wire format",
        arguments: [
            LoadTarget.time(seconds: 45, maxSeconds: 60, loadLb: nil),
            .distance(meters: 500, maxMeters: nil, loadLb: nil, seconds: 118),
            .assisted(assistLb: 40),
            .load(lb: 185),
        ])
    func roundTrips(_ target: LoadTarget) throws {
        let data = try JSONEncoder().encode(target)
        #expect(try WireFormat.decoder().decode(LoadTarget.self, from: data) == target)
    }

    @Test("an assisted lift starts from its help, a carry from its load")
    func startingPounds() {
        #expect(LoadTarget.assisted(assistLb: 40).loadLb == 40)
        #expect(LoadTarget.distance(meters: 40, loadLb: 70).loadLb == 70)
        #expect(LoadTarget.time(seconds: 30).loadLb == nil)
    }
}
