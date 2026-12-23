import Foundation
import Testing

@testable import DesignSystem

@Suite("Lift guides")
struct LiftGuideTests {
    @Test("a catalog lift has cues, each with the coach it comes from")
    func bench() throws {
        let guide = try #require(LiftGuide.of("barbell-bench-press"))
        #expect((1...4).contains(guide.cues.count))
        #expect(guide.cues.allSatisfy { !guide.coach(of: $0).isEmpty })
        #expect(guide.fixes.allSatisfy { !guide.coach(of: $0).isEmpty })
    }

    @Test("every lift's guide loads and links to a coach's own page once")
    func everyLift() {
        #expect(LiftGuide.file.lifts.count == 1749)
        for id in LiftGuide.file.lifts.keys {
            let sources = LiftGuide.of(id)?.sources ?? []
            #expect(!sources.isEmpty, "\(id)")
            #expect(Set(sources.map(\.url)).count == sources.count, "\(id)")
            #expect(sources.allSatisfy { $0.url.scheme == "https" }, "\(id)")
        }
    }

    @Test("a guide opens inside its budget once the file is read")
    func opensFast() throws {
        LiftGuide.warm()
        _ = LiftGuide.of("barbell-bench-press")
        let clock = ContinuousClock()
        // The fastest of ten: other tests beside it only add to a run.
        let times = (0..<10).map { _ in clock.measure { _ = LiftGuide.of("barbell-bench-press")?.sources } }
        let fastest = try #require(times.min())
        // The budget's reason is in perf-budgets.json.
        let limit = try Self.budget("lift_guide")
        #expect(fastest < .milliseconds(limit), "lift_guide took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/DesignSystemTests/LiftGuideTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }

    @Test("a lift the lifter made has no guide")
    func custom() {
        #expect(LiftGuide.of("cx_01J0000000000000000000000") == nil)
    }
}
