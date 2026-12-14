import CoreGraphics
import Testing

@testable import Logging

@Suite("Swiping between lifts")
struct ExerciseRowTests {
    @Test("a sideways swipe goes to the next lift leftward and the one before rightward")
    func swipeStep() {
        #expect(ExerciseRow.swipeStep(CGSize(width: -80, height: 10)) == 1)
        #expect(ExerciseRow.swipeStep(CGSize(width: 90, height: -20)) == -1)
    }

    @Test("a scroll or a short drag is no swipe")
    func notASwipe() {
        #expect(ExerciseRow.swipeStep(CGSize(width: -30, height: 0)) == nil)
        #expect(ExerciseRow.swipeStep(CGSize(width: -80, height: 70)) == nil)
        #expect(ExerciseRow.swipeStep(CGSize(width: 5, height: 300)) == nil)
    }

    @Test("the neighbour stops at the first and the last lift")
    func neighbour() {
        let rows = ["a", "b", "c"].enumerated().map { ExerciseRow(id: $1, index: $0, entries: []) }
        #expect(ExerciseRow.neighbour(of: "a", in: rows, step: 1)?.id == "b")
        #expect(ExerciseRow.neighbour(of: "b", in: rows, step: -1)?.id == "a")
        #expect(ExerciseRow.neighbour(of: "c", in: rows, step: 1) == nil)
        #expect(ExerciseRow.neighbour(of: "a", in: rows, step: -1) == nil)
        #expect(ExerciseRow.neighbour(of: nil, in: rows, step: 1) == nil)
    }
}
