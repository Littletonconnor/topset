import Testing
import simd

@testable import DesignSystem

@MainActor
@Suite("The lifter's inks")
struct LifterInksTests {
    @Test("the body, the kit and the worked muscles come out in each hour's own inks", arguments: TrailLight.allCases)
    func inks(light: TrailLight) {
        for drawn in [LifterInks.drawn, .drawnHighContrast] {
            let change = InkChange(from: drawn, to: light.lifter)
            #expect(simd_distance(change(drawn.body), light.lifter.body) < 0.001)
            #expect(simd_distance(change(drawn.kit), light.lifter.kit) < 0.001)
            #expect(simd_distance(change(drawn.muscle), light.lifter.muscle) < 0.001)
        }
    }
}
