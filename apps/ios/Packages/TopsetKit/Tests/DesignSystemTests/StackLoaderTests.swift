import Foundation
import Testing

@testable import DesignSystem

@MainActor
@Suite("Stack loader")
struct StackLoaderTests {
    @Test("the bars light up 0, 1, 2, 3 and round again, a quarter second apart")
    func cycle() {
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let lit = (0..<5).map { StackLoader.lit(at: start.addingTimeInterval(Double($0) * 0.25 + 0.01)) }
        #expect(lit == [0, 1, 2, 3, 0])
    }
}
