import SwiftUI
import Testing

@testable import DesignSystem

@Suite("A gym in a row")
struct GymFloorShapeTests {
    @Test("the pieces fit the page without touching", arguments: [320.0, 393, 700])
    func fits(width: Double) {
        let pieces: [GymFloor.Piece] = [.cable, .rack(hasBench: true), .dumbbells]
        let shape = GymFloorShape(width: width, pieces: pieces)
        let edges = zip(pieces, shape.places).map {
            ($1 - $0.reach.left * shape.scale, $1 + $0.reach.right * shape.scale)
        }
        #expect(edges.allSatisfy { $0.0 >= 0 && $0.1 <= width })
        #expect(zip(edges, edges.dropFirst()).allSatisfy { $0.1 <= $1.0 + 0.001 })
    }

    @Test("one piece stands in the middle")
    func one() {
        #expect(GymFloorShape(width: 400, pieces: [.mat]).places == [200])
    }
}
