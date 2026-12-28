import SwiftUI
import Testing

@testable import DesignSystem

@MainActor
@Suite("Light on the trail")
struct TrailLightTests {
    @Test("the sky follows the hour")
    func hours() {
        #expect([6, 9, 16, 18, 22, 3].map { TrailLight(hour: $0) } == [.dusk, .day, .day, .dusk, .night, .night])
    }

    /// WCAG 2 asks for 4.5:1. A mix of two colours that pass passes too, so the bands' blends need no check.
    @Test("words read on every part of a sky and on the mountains under it", arguments: TrailLight.allCases)
    func words(light: TrailLight) {
        for color in light.sky + light.wordSky + [light.far.lit, light.far.shade, light.haze] {
            #expect(contrast(light.ink, on: color, .light) >= 4.5)
        }
    }

    @Test("words read across the plate of a sky made for them", arguments: TrailLight.allCases)
    func plate(light: TrailLight) {
        #expect(contrast(light.ink, on: light.wordPlate.rim, .light) >= 4.5)
        #expect(contrast(light.ink, on: light.wordPlate.face, .light) >= 4.5)
    }

    @Test("white and the quieter ink read on the ground", arguments: TrailLight.allCases)
    func ground(light: TrailLight) {
        for color in [light.ground, light.deepGround] {
            #expect(contrast(.white, on: color, .light) >= 4.5)
            #expect(contrast(light.groundInk, on: color, .light) >= 4.5)
        }
    }
}
