import Testing

@testable import Training

@Suite("Live best")
struct LiveBestTests {
    let bench = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
    let warmUp = SetInput(type: .warmup, loadLb: 135, reps: 5, rpe: nil)
    let top = SetInput(type: .working, loadLb: 185, reps: 8, rpe: 8)

    @Test("beating the old best by 1% or more is a best, from the set that did it")
    func best() throws {
        let best = try #require(
            LiveBest.find(sets: [warmUp, top], traits: bench, previousBestLb: 240, isCalibrating: false))
        #expect(best.setIndex == 1)
        #expect(best.e1rmLb == 247)
        #expect(best.upLb == 7)
        #expect(!best.isQuiet)
    }

    @Test("under 1% up, a first time, or a lift still finding its weight is not")
    func notYet() {
        #expect(LiveBest.find(sets: [top], traits: bench, previousBestLb: 246, isCalibrating: false) == nil)
        #expect(LiveBest.find(sets: [top], traits: bench, previousBestLb: nil, isCalibrating: false) == nil)
        #expect(LiveBest.find(sets: [top], traits: bench, previousBestLb: 200, isCalibrating: true) == nil)
    }

    @Test("warm-ups never count")
    func warmUpsNeverCount() {
        let heavyWarmUp = SetInput(type: .warmup, loadLb: 225, reps: 5, rpe: nil)
        #expect(LiveBest.find(sets: [heavyWarmUp], traits: bench, previousBestLb: 200, isCalibrating: false) == nil)
    }

    @Test("a jump over 15% is still a best, but quiet: it may be a typo")
    func typo() {
        let best = LiveBest.find(sets: [top], traits: bench, previousBestLb: 200, isCalibrating: false)
        #expect(best?.isQuiet == true)
    }

    @Test("checking a long lift for a best takes a sliver of the 50 ms log-a-set budget")
    func fast() throws {
        let sets = [warmUp] + Array(repeating: top, count: 11)
        let clock = ContinuousClock()
        let times = (0..<200).map { _ in
            clock.measure { _ = LiveBest.find(sets: sets, traits: bench, previousBestLb: 240, isCalibrating: false) }
        }
        // Logging a set may spend 50 ms in all; this keeps a wide margin. The fastest run: the shared runner
        // pausing the test or running other tests beside it only adds to a run.
        #expect(try #require(times.min()) < .milliseconds(1))
    }
}
