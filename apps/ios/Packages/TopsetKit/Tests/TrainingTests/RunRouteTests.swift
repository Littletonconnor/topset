import Foundation
import Testing

@testable import Training

@Suite("The route a finished run keeps")
struct RunRouteTests {
    /// A place `north` metres up from the start.
    func place(_ north: Double) -> RunTrack.Point { .init(latitude: 40 + north / 111_195, longitude: -74) }

    func line(_ metres: ClosedRange<Int>, by step: Int) -> [RunTrack.Point] {
        stride(from: metres.lowerBound, through: metres.upperBound, by: step).map { place(Double($0)) }
    }

    @Test("places close together are thinned, and it still ends where the lifter did")
    func thinned() throws {
        let route = try #require(RunRoute(lines: [line(0...102, by: 1)]))
        let kept = try #require(route.lines.first)
        #expect(kept.count < 24)
        #expect(route.start == place(0))
        #expect(route.finish == place(102))
    }

    @Test("its file gives back the same route, pauses and all, to about a metre")
    func text() throws {
        let route = try #require(RunRoute(lines: [line(0...500, by: 10), line(900...1000, by: 10)]))
        let read = try #require(RunRoute(text: route.text))
        #expect(read.lines.map(\.count) == route.lines.map(\.count))
        for (one, other) in zip(read.lines.joined(), route.lines.joined()) {
            #expect(RunTrack.metres(from: one, to: other) < 1.5)
        }
        // Reading it back changes nothing more.
        #expect(RunRoute(text: read.text) == read)
    }

    @Test(
        "a file that holds no route is none", arguments: ["", "hello", "4000000 -7400000", "1\n2\n3", "9900000 0\n0 0"])
    func notARoute(text: String) {
        #expect(RunRoute(text: text) == nil)
    }

    @Test("a tracked run's route leaves out the lone bad fix, and a treadmill has none")
    func tracked() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        func fix(_ second: Double, _ north: Double) -> RunTrack.Fix {
            .init(at: start.addingTimeInterval(second), latitude: place(north).latitude, longitude: -74, accuracy: 5)
        }
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        #expect(RunRoute(track) == nil)
        track.add(fix(0, 3000))
        for step in 1...20 { track.add(fix(Double(step) * 3, Double(step) * 5)) }
        let route = try #require(RunRoute(track))
        #expect(route.lines.count == 1)
        #expect(route.mapFrame == track.mapFrame(keeping: nil))
    }
}
