import Store
import Testing

@testable import Programs

@Suite("Picking muscles to bring up")
struct BringUpPickScreenTests {
    @Test("a tap picks or drops a muscle, and a third takes the place of the first")
    func toggle() {
        #expect(BringUpPickScreen.toggled(.chest, in: []) == [.chest])
        #expect(BringUpPickScreen.toggled(.chest, in: [.chest, .back]) == [.back])
        #expect(BringUpPickScreen.toggled(.calves, in: [.chest, .back]) == [.back, .calves])
    }
}
