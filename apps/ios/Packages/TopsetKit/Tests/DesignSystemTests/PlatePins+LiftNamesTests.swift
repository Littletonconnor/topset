import Testing

@testable import DesignSystem

@Suite("Lift names under the pins")
struct PlatePinsLiftNamesTests {
    @Test(
        "a name breaks between words, never inside one, where its longer line is shortest",
        arguments: [
            ("Curl", "Curl", " "), ("Preacher Curl", "Preacher", "Curl"), ("Clean and Jerk", "Clean", "and Jerk"),
            (" ", " ", " "),
        ])
    func lines(label: String, first: String, second: String) {
        let lines = PlatePins.LiftNames.lines(label)
        #expect(lines.first == first)
        #expect(lines.second == second)
    }
}
