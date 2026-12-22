import Testing

@testable import Training

@Suite("Split words")
struct SplitWordsTests {
    @Test("the first mile says its time once; later ones add the total")
    func spoken() {
        #expect(SplitWords.spoken(split: 1, seconds: 540, total: 540, unit: .mi) == "Mile 1. 9 minutes.")
        #expect(
            SplitWords.spoken(split: 3, seconds: 532, total: 1570, unit: .mi)
                == "Mile 3. 8 minutes, 52 seconds. Total time, 26 minutes, 10 seconds.")
        #expect(
            SplitWords.spoken(split: 12, seconds: 301, total: 3661, unit: .km)
                == "Kilometer 12. 5 minutes, 1 second. Total time, 1 hour, 1 minute, 1 second.")
    }
}
