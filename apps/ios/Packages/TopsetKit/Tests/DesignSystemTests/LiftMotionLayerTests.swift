import Foundation
import Testing

@testable import DesignSystem

@Suite("The pieces of a moving drawing")
struct LiftMotionLayerTests {
    private func layer(_ json: String) throws -> LiftMotionLayer {
        let drawn = try JSONDecoder().decode(LiftMotionLayer.Drawn.self, from: Data(json.utf8))
        return try LiftMotionLayer(drawn, corner: SIMD2(100, 100), side: 1000)
    }

    @Test("a piece that turns carries its points and its plate round with it")
    func turns() throws {
        // A quarter turn about the drawing's corner.
        let bar = try layer(
            #"{"ink":"kit","shapes":[3],"points":[1100,100,1100,200,1000,100],"about":[100,100],"moves":[[0,0,15708]]}"#
        )
        #expect(bar.points(at: 0)[0] == SIMD2(1, 0))
        let end = bar.points(at: 1)[0]
        #expect(abs(end.x) < 0.001 && abs(end.y - 1) < 0.001)
        #expect(bar.moved(SIMD2(1, 0), at: 1) == end)
    }

    @Test("a piece that bends passes through each moment and stays between them")
    func bends() throws {
        let thigh = try layer(
            #"{"ink":"body","cut":"opens","shapes":[2],"points":[100,100,200,100],"bends":[[0,100,0,0],[0,100,0,0]]}"#)
        #expect(abs(thigh.points(at: 0.5)[0].y - 0.1) < 0.000_1)
        #expect(abs(thigh.points(at: 1)[0].y - 0.2) < 0.000_1)
        #expect(abs(thigh.points(at: 0.25)[0].y - 0.05) < 0.000_1)
        #expect(thigh.line(at: 0) == 0)
        #expect(thigh.line(at: 1) == LiftMotionLayer.line)
    }

    @Test("a file whose points don't match its outlines is refused")
    func mismatched() {
        #expect(throws: DecodingError.self) {
            try layer(#"{"ink":"body","shapes":[3],"points":[100,100,200,100]}"#)
        }
    }
}
