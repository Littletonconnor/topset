import Foundation
import Testing

@testable import Training

@Suite("A run's route from a watch or another app")
struct RunRouteRecordedTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func time(_ from: Double, _ minutes: Double) -> DateInterval {
        DateInterval(start: start.addingTimeInterval(from * 60), duration: minutes * 60)
    }

    @Test("every piece from the app that covers it, in order, and nothing from a second app")
    func pieces() {
        let recorded: [RunRoute.Recorded] = [
            .init(app: "watch", time: time(16, 14)), .init(app: "strava", time: time(0, 20)),
            .init(app: "watch", time: time(0, 15)), .init(app: "watch", time: time(60, 20)),
        ]
        #expect(RunRoute.pieces(of: recorded, during: time(0, 30)) == [2, 0])
    }

    @Test("a route from another part of the day, or of only a little of it, isn't this run's")
    func elsewhere() {
        let run = time(0, 30)
        #expect(RunRoute.pieces(of: [], during: run).isEmpty)
        #expect(RunRoute.pieces(of: [.init(app: "watch", time: time(45, 30))], during: run).isEmpty)
        #expect(RunRoute.pieces(of: [.init(app: "watch", time: time(20, 30))], during: run).isEmpty)
    }

    @Test("a watch wandering on the spot in a gym draws no route")
    func wandering() {
        func line(_ metres: Double) -> [RunTrack.Point] {
            [.init(latitude: 40, longitude: -74), .init(latitude: 40 + metres / 111_195, longitude: -74)]
        }
        #expect(RunRoute(recorded: [line(40)]) == nil)
        #expect(RunRoute(recorded: [line(400)]) != nil)
    }
}
