import Foundation
import Store
import Testing
import Training

@testable import History

@Suite("Then and now")
struct ThenAndNowTests {
    private func day(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400)
    }

    private func history(_ sets: [(day: Int, load: Double, reps: Int)]) -> ExerciseHistory {
        ExerciseHistory(
            sets.enumerated().map { index, set in
                (
                    id: "\(index)", date: day(set.day),
                    sets: [SetInput(type: .working, loadLb: set.load, reps: set.reps, rpe: 8)]
                )
            }, traits: ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral))
    }

    @Test("the first weight and the heaviest since, for the same reps")
    func climb() {
        let story = ThenAndNow(history([(0, 205, 6), (30, 225, 6), (60, 265, 3), (90, 255, 6)]))
        #expect(story?.reps == 6)
        #expect(story?.thenLb == 205)
        #expect(story?.thenDate == day(0))
        #expect(story?.nowLb == 255)
        #expect(story?.isNew == true)
    }

    @Test("an older best is still the story, without the gold")
    func older() {
        let story = ThenAndNow(history([(0, 205, 6), (40, 255, 6), (60, 235, 6)]))
        #expect(story?.nowDate == day(40))
        #expect(story?.isNew == false)
    }

    @Test("nothing to tell in the first four weeks, with no gain, or long after the best")
    func none() {
        #expect(ThenAndNow(history([])) == nil)
        #expect(ThenAndNow(history([(0, 205, 6), (14, 225, 6)])) == nil)
        #expect(ThenAndNow(history([(0, 205, 6), (40, 205, 6)])) == nil)
        #expect(ThenAndNow(history([(0, 205, 6), (40, 225, 6), (200, 205, 6)])) == nil)
    }
}
