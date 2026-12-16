import Testing
import UIKit

@testable import DesignSystem

@Suite("Exercise drawings")
struct ExerciseIconTests {
    @Test("every drawing the catalog uses is in the asset catalog, light and dark")
    func everyDrawingLoads() {
        let dark = UITraitCollection(userInterfaceStyle: .dark)
        for name in ExerciseIconMap.allDrawings {
            #expect(
                UIImage(named: "exercise-\(name)", in: ExerciseIconMap.bundle, with: nil) != nil, "\(name) is missing")
            #expect(
                UIImage(named: "exercise-\(name)", in: ExerciseIconMap.bundle, compatibleWith: dark) != nil,
                "\(name) dark is missing")
        }
    }

    @Test("an exercise without a drawing of its own gets the fallback")
    func unknownFallsBack() {
        #expect(ExerciseIconMap.drawing(for: "not-a-real-exercise") == "other")
    }
}
