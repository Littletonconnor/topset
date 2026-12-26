import Testing

@testable import Training

@Suite("A weekly cardio target")
struct CardioTargetTests {
    private func weeks(_ minutes: Double...) -> [Double] { minutes.map { $0 * 60 } }

    @Test("a usual week is the mean of the weeks since the first with cardio, an empty one after it counted")
    func usual() {
        #expect(CardioTarget.usual(weeks: weeks(64, 82, 71, 84)) == 75)
        #expect(CardioTarget.usual(weeks: weeks(0, 0, 60, 0)) == 30)
        #expect(CardioTarget.usual(weeks: weeks(0, 0, 0, 1)) == 5)
        #expect(CardioTarget.usual(weeks: weeks(0, 0, 0, 0)) == nil)
    }

    @Test("the target opens a little over a usual week, and at an hour with no cardio yet")
    func suggested() {
        #expect(CardioTarget.suggested(usual: 75) == 90)
        #expect(CardioTarget.suggested(usual: 5) == 10)
        #expect(CardioTarget.suggested(usual: nil) == 60)
        #expect(CardioTarget.suggested(usual: 2000) == 900)
    }

    @Test("minutes to go stop at 0")
    func toGo() {
        #expect(CardioTarget.toGo(62, of: 90) == 28)
        #expect(CardioTarget.toGo(120, of: 90) == 0)
    }
}
