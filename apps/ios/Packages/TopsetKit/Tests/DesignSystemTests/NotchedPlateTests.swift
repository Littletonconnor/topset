import Foundation
import Testing

@testable import DesignSystem

@MainActor
@Suite("A month or a year as a plate")
struct NotchedPlateTests {
    @Test("a notch for every day trained, in order round the rim")
    func notches() {
        let days = [11, 10, 0, 12]
        let notches = NotchedPlate.notches(days)
        #expect(notches.count == 33)
        #expect(notches == notches.sorted())
        #expect(notches.allSatisfy { $0 > 0 && $0 < 2 * .pi })
        #expect(!notches.contains { $0 > .pi && $0 < 1.5 * .pi })
    }

    @Test("nothing trained has none")
    func empty() {
        #expect(NotchedPlate.notches([]).isEmpty)
        #expect(NotchedPlate.notches([0, 0]).isEmpty)
    }
}
