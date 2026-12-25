import HistoryFiles
import Testing

@testable import Onboarding

@MainActor
@Suite("Checking pictures")
struct PicturesTextTests {
    @Test("sets at one weight share it, and a lift with no weight shows its reps")
    func sets() {
        let bench: [PictureLog.LoggedSet] = [
            .init(loadLb: 185, reps: 8), .init(loadLb: 185, reps: 7), .init(loadLb: 175, reps: 9),
        ]
        #expect(PicturesText.sets(bench) == "185 lb × 8, 7 · 175 lb × 9")
        #expect(PicturesText.sets([.init(loadLb: nil, reps: 12), .init(loadLb: nil, reps: 10)]) == "× 12, 10")
    }
}
