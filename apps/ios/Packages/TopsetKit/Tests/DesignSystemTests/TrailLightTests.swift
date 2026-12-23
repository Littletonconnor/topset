import Testing

@testable import DesignSystem

@MainActor
@Suite("Light on the trail")
struct TrailLightTests {
    @Test("the sky follows the hour")
    func hours() {
        #expect([6, 9, 16, 18, 22, 3].map { TrailLight(hour: $0) } == [.dusk, .day, .day, .dusk, .night, .night])
    }
}
