import XCTest

/// Opens the app and switches tabs for a while, for a sampler outside to watch.
final class TabProfileTests: XCTestCase {
    private let file = FileManager.default.temporaryDirectory.appending(path: "topset-perf.json")

    @MainActor func testTabs() {
        // Logging a year takes the first launch a while.
        let seeded = Launch.app(.init(seed: "year"))
        Launch.settle(60)
        seeded.terminate()
        for _ in 0..<4 {
            let app = Launch.app(.init(seeded: false, fresh: false))
            Launch.settle(12)
            app.terminate()
        }
        let app = Launch.app(.init(seeded: false, fresh: false, perfFile: file))
        Launch.settle(20)
        let tabs = ["Train", "History", "You", "Today"].map { name in
            let frame = (app.tabBars.firstMatch.exists ? app.tabBars.buttons : app.buttons)[name].firstMatch.frame
            return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY))
        }
        var turns: [String] = []
        for round in 0..<20 {
            for (index, tab) in tabs.enumerated() {
                let start = Date()
                tab.tap()
                Launch.settle(0.6)
                let end = Date()
                Launch.settle(0.6)
                let longest = PerfReport(file: file)?.longestTurn(from: start, to: end) ?? -1
                turns.append("round \(round) tab \(index) longest_turn_ms \(longest)")
            }
        }
        let attachment = XCTAttachment(string: turns.joined(separator: "\n"))
        attachment.name = "turns"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.terminate()
    }
}
