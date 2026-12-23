import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("The lifter in the landscape")
struct LiftSceneTests {
    @Test("every drawing has a lowest line, so every lifter stands on the ground")
    func feet() throws {
        for drawing in ExerciseIconMap.allDrawings {
            let feet = try #require(DrawingFeet.measure(drawing), "\(drawing) has none")
            #expect(feet > 0.5 && feet <= 1, "\(drawing): \(feet)")
        }
    }

    @Test("the lowest line is on the ground, and the whole drawing is in the picture", arguments: [0.6, 0.85, 1.0])
    func stands(feet: CGFloat) {
        let layout = LiftSceneLayout(size: CGSize(width: 370, height: 148), across: 0.5)
        let place = layout.place(feet: feet)
        #expect(abs(place.height + layout.figure * feet - layout.ground) < 0.001)
        #expect(place.height > -layout.figure * 0.03)
    }

    @Test("the sun is never behind the lifter", arguments: [0.3, 0.5, 0.7])
    func sun(across: CGFloat) {
        let layout = LiftSceneLayout(size: CGSize(width: 370, height: 148), across: across)
        let lifter = layout.size.width * across
        #expect(layout.sun.minX > lifter + layout.figure / 2 || layout.sun.maxX < lifter - layout.figure / 2)
        #expect(layout.sun.minX > 0 && layout.sun.maxX < layout.size.width)
    }

    @Test("a card's sun is clear of its words", arguments: [88, 132])
    func words(height: CGFloat) {
        let layout = LiftSceneLayout(size: CGSize(width: 358, height: height), across: 0.79)
        #expect(layout.sun.minX > 220 && layout.sun.maxX < layout.size.width)
    }
}
