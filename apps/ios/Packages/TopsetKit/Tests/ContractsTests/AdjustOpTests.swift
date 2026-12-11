import Foundation
import Testing

@testable import Contracts

@Suite("Adjust ops")
struct AdjustOpTests {
    @Test("every op round-trips")
    func roundTrips() throws {
        let ops: [AdjustOp] = [
            .scaleLoad(slotKey: nil, pct: -10),
            .changeSets(slotKey: "push-a.1", delta: -1),
            .setLoad(slotKey: "push-a.2", loadLb: 62.5),
            .swapExercise(slotKey: "push-a.3", exerciseID: "cable-fly"),
            .skipExercise(slotKey: "push-a.4"),
        ]
        let again = try WireFormat.decoder().decode([AdjustOp].self, from: WireFormat.encoder().encode(ops))
        #expect(again == ops)
    }

    @Test("a whole-session op leaves slot_key out, as the schema reads it")
    func wholeSession() throws {
        let data = try WireFormat.encoder().encode(AdjustOp.scaleLoad(slotKey: nil, pct: -10))
        #expect(String(decoding: data, as: UTF8.self) == #"{"op":"scale_load","pct":-10}"#)
    }

    @Test("a session adjustment carries its changes")
    func adjustment() throws {
        let json = #"{"date":"2026-12-16","day_key":"push-a","changes":[{"op":"skip_exercise","slot_key":"push-a.3"}]}"#
        let adjustment = try WireFormat.decoder().decode(SessionAdjustment.self, from: Data(json.utf8))
        #expect(adjustment.changes == [.skipExercise(slotKey: "push-a.3")])
    }
}
