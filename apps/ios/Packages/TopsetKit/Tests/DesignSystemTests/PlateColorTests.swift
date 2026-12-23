import Testing

@testable import DesignSystem

@MainActor
@Suite("A colour per person")
struct PlateColorTests {
    @Test("the lifter is blue, friends take the others in turn, and none of them is blue")
    func places() {
        #expect(PlateColor(place: 0) == .blue)
        #expect((1...3).map { PlateColor(place: $0) } == [.red, .yellow, .green])
        #expect(!(1...40).contains { PlateColor(place: $0) == .blue })
        #expect(PlateColor(place: 8) == .red)
    }
}
