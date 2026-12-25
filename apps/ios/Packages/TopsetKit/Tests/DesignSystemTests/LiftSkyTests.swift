import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The sky a lift's chart is drawn on")
struct LiftSkyTests {
    @Test("the lifter stands at the size asked for, just in front of where the ground starts", arguments: [104, 170])
    func stands(figure: CGFloat) {
        let layout = LiftSky.layout(CGSize(width: 402, height: 536), floor: 432, lifter: 300, figure: figure)
        #expect(abs(layout.figure - figure) < 0.01)
        #expect(abs(layout.ground - 435) < 0.01)
        #expect(abs(layout.place(feet: 1).width + figure / 2 - 300) < 0.01)
    }
}
