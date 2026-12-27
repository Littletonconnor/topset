import Foundation
import Testing

@testable import Training

@Suite("Run events")
struct RunEventTests {
    let at = Date(timeIntervalSinceReferenceDate: 788_918_400.123_456)

    @Test("every event reads back as the same event")
    func roundTrip() {
        let events: [RunEvent] = [
            .fix(.init(at: at, latitude: 40.712_776_123, longitude: -74.005_974, accuracy: 4.9, altitude: -1.25)),
            .fix(.init(at: at, latitude: 1e-7, longitude: 0, accuracy: 5)),
            .beat(bpm: 141.5, at: at), .steps(total: 812, phoneMetres: 640.25, at: at),
            .steps(total: 0, phoneMetres: nil, at: at), .pause(at), .resume(at), .reopened(metres: 210.5, at: at),
            .reopened(metres: nil, at: at), .tick(at), .display(metres: 804.672, at: at),
            .speed(1.341_12, at: at),
        ]
        for event in events { #expect(RunEvent(line: event.line) == event) }
    }

    @Test("a line cut short, or not an event, is no event")
    func broken() {
        for line in ["", "f", "f 788918400.1 40.7 -74", "b 788918400.1", "s 788918400.1 x -", "p nan", "x 1 2"] {
            #expect(RunEvent(line: line) == nil)
        }
    }
}
