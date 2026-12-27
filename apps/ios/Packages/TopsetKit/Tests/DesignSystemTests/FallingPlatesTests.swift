import Foundation
import Testing

@testable import DesignSystem

@Suite("Falling plates")
struct FallingPlatesTests {
    @Test("they keep clear of the cup and the words, and in the picture")
    func clear() {
        #expect(FallingPlates.plates.count > 10)
        for plate in FallingPlates.plates {
            #expect(!(0.2..<0.8 ~= plate.across))
            #expect(0...1 ~= plate.across && 0...0.75 ~= plate.down)
        }
    }
}
