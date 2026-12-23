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
        #expect(LiftGuide.file.lifts.count == 694)
        for id in LiftGuide.file.lifts.keys {
            let sources = LiftGuide.of(id)?.sources ?? []
            #expect(!sources.isEmpty, "\(id)")
            #expect(Set(sources.map(\.url)).count == sources.count, "\(id)")
            #expect(sources.allSatisfy { $0.url.scheme == "https" }, "\(id)")
        }
    }

    @Test("a lift the lifter made has no guide")
    func custom() {
        #expect(LiftGuide.of("cx_01J0000000000000000000000") == nil)
    }
}
