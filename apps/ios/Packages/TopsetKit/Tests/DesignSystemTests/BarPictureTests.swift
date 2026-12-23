import Testing

@testable import DesignSystem

@MainActor
@Suite("A plate sliding onto the bar")
struct BarPictureTests {
    @Test("the plates at rest stay as drawn for the whole slide")
    func rests() {
        let slide = stride(from: 3.05, to: 4, by: 0.05).map { BarMoment(loaded: $0, of: 8) }
        #expect(slide.allSatisfy { $0.settled == 3 && $0.sliding > 0 })
    }

    @Test("a loaded bar has nothing on its way, also when the spring runs past the end")
    func settles() {
        for loaded in [8, 8.04] {
            let moment = BarMoment(loaded: loaded, of: 8)
            #expect(moment.settled == 8 && moment.sliding == 0)
        }
    }

    @Test("an empty bar has none")
    func empty() {
        #expect(BarMoment(loaded: 0, of: 0) == BarMoment(loaded: 0, of: 3))
    }
}
