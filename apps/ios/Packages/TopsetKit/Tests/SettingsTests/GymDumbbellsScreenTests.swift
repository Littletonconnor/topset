import DesignSystem
import Testing

@testable import Settings

@MainActor
@Suite("My gym's dumbbells")
struct GymDumbbellsScreenTests {
    @Test("the rack has every dumbbell from the lightest to the heaviest")
    func rack() {
        #expect(GymDumbbellsScreen.rack(from: 5, to: 20, by: 5) == ["5", "10", "15", "20"])
        #expect(GymDumbbellsScreen.rack(from: 5, to: 5, by: 5) == ["5"])
        // Half typed: the heaviest is under the lightest for a moment.
        #expect(GymDumbbellsScreen.rack(from: 50, to: 5, by: 5).isEmpty)
    }

    @Test("more than the picture holds shows every other one, never too many")
    func many() {
        let rack = GymDumbbellsScreen.rack(from: 5, to: 100, by: 2.5)
        #expect(rack.prefix(3) == ["5", "10", "15"])
        #expect(GymDumbbellsScreen.rack(from: 1, to: 250, by: 1).count <= OwnKit.mostDumbbells)
    }
}
