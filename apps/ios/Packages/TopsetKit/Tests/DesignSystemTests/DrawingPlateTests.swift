import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The plates in the drawings")
struct DrawingPlateTests {
    @Test("every plate is in a drawing the app has, inside its square")
    func inside() {
        #expect(!DrawingPlate.held.isEmpty)
        for (drawing, plates) in DrawingPlate.held {
            #expect(ExerciseIconMap.allDrawings.contains(drawing), "\(drawing) isn't a drawing")
            for plate in plates {
                #expect(plate.radius > 0.05 && plate.radius < 0.2)
                #expect(plate.x - plate.radius >= 0 && plate.x + plate.radius <= 1)
                #expect(plate.y - plate.radius >= 0 && plate.y + plate.radius <= 1)
            }
        }
    }
}
