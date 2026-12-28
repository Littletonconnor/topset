import Foundation
import Store
import Testing
import Training

@testable import Logging

@MainActor
@Suite("The question under a mistyped weight")
struct LoadCheckTests {
    private func set(_ loadLb: Double) -> WorkoutSet {
        let set = WorkoutSet(position: 1, row: .init(type: .working, loadLb: loadLb, reps: 8))
        set.completedAt = .now
        return set
    }

    @Test("names today's other sets, else last time, else only the weight")
    func words() {
        let odd = set(1850)
        let last = [SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8)]
        #expect(LoadQuestion.text(odd, among: [odd], lastSets: last) == "1850 lb? Last time 185 lb.")
        #expect(
            LoadQuestion.text(odd, among: [odd, set(190)], lastSets: last)
                == "1850 lb? Your other sets are at 190 lb.")
        #expect(LoadQuestion.text(odd, among: [odd], lastSets: []) == "1850 lb?")
    }
}
