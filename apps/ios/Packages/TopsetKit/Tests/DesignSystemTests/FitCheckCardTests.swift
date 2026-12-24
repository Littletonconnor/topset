import Testing

@testable import DesignSystem

@MainActor
@Suite("Fit check card")
struct FitCheckCardTests {
    private let days = FitCheckCard.Row("Days", detail: "4 a week", status: .ok)
    private let time = FitCheckCard.Row("Time", detail: "About 50 min a day", status: .ok)
    private let kit = FitCheckCard.Row("Equipment", detail: "Leg Press needs a leg press", status: .fix)
    private let lifts = FitCheckCard.Row("New lifts", detail: "2 new", status: .note)

    @Test("what to fix comes first, then the notes; what fits isn't among them")
    func order() {
        #expect(FitCheckCard.shown([days, lifts, time, kit]) == [3, 1])
        #expect(FitCheckCard.shown([days, time]).isEmpty)
    }

    @Test("what fits is named in one line")
    func fits() {
        #expect(FitCheckCard.fits([days, time]) == "Days and time fit")
        #expect(FitCheckCard.fits([time]) == "Time fits")
        #expect(FitCheckCard.fits([days]) == "Days fit")
    }
}
