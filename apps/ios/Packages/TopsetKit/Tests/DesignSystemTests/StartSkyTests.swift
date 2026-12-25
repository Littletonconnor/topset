import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Starts on the sky")
struct StartSkyTests {
    private func sky(_ minutes: [Int]) -> StartSky {
        StartSky(
            title: "", dots: minutes.map { .init(minutes: $0, day: "") }, line: .init(minutes: 1050, text: ""),
            light: .day)
    }

    @Test("earlier is higher, and everything stays between the words and the ground")
    func order() {
        let sky = sky([1080, 1300])
        #expect(sky.y(1050) == StartSky.highest)
        #expect(sky.y(1300) == StartSky.lowest)
        #expect(sky.y(1080) < sky.y(1300))
    }

    @Test("a few minutes' difference looks small")
    func small() {
        let sky = sky([1080, 1085])
        #expect(sky.y(1085) - sky.y(1080) < 5)
        #expect(sky.y(1085) < StartSky.lowest)
    }
}
