import Testing

@testable import DesignSystem

@MainActor
@Suite("Plate picker")
struct PlatePickerTests {
    private let plates = [45.0, 25, 10].map { PlatePicker.Plate(loadLb: $0, stamped: $0, name: "") }

    @Test("a tap adds a plate the gym lacks and takes away one it has, heaviest first")
    func toggled() {
        #expect(PlatePicker.toggled(45, in: plates, selected: [25]) == [45, 25])
        #expect(PlatePicker.toggled(25, in: plates, selected: [45, 25, 10]) == [45, 10])
    }
}
