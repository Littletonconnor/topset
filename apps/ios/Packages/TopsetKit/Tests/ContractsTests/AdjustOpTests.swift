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
            .skipDay,
            .moveDay(to: "2026-12-17"),
            .addFromDay(dayKey: "push-b", slotKey: "push-b.1", sets: 2),
        ]
        let again = try WireFormat.decoder().decode([AdjustOp].self, from: WireFormat.encoder().encode(ops))
        #expect(again == ops)
    }

    @Test("a whole-session op leaves slot_key out, as the schema reads it")
    func wholeSession() throws {
        let data = try WireFormat.encoder().encode(AdjustOp.scaleLoad(slotKey: nil, pct: -10))
        #expect(String(decoding: data, as: UTF8.self) == #"{"op":"scale_load","pct":-10}"#)
    }

    @Test("a rest day and a moved day write what the schema reads")
    func wholeDay() throws {
        let rest = try WireFormat.encoder().encode(AdjustOp.skipDay)
        #expect(String(decoding: rest, as: UTF8.self) == #"{"op":"skip_day"}"#)
        let moved = try WireFormat.encoder().encode(AdjustOp.moveDay(to: "2026-12-17"))
        #expect(String(decoding: moved, as: UTF8.self) == #"{"op":"move_day","to":"2026-12-17"}"#)
        let added = try WireFormat.encoder().encode(AdjustOp.addFromDay(dayKey: "a", slotKey: "a.1", sets: 2))
        #expect(
            String(decoding: added, as: UTF8.self) == #"{"from_day":"a","op":"add_from_day","sets":2,"slot_key":"a.1"}"#
        )
    }

    @Test("a session adjustment carries its changes")
    func adjustment() throws {
        let json = #"{"date":"2026-12-16","day_key":"push-a","changes":[{"op":"skip_exercise","slot_key":"push-a.3"}]}"#
        let adjustment = try WireFormat.decoder().decode(SessionAdjustment.self, from: Data(json.utf8))
        #expect(adjustment.changes == [.skipExercise(slotKey: "push-a.3")])
    }
}
