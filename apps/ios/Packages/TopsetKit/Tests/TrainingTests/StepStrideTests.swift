import Testing

@testable import Training

@Suite("Stride from steps")
struct StepStrideTests {
    typealias Stretch = StepStride.Stretch

    @Test("before anything is learned, a typical stride for the gait")
    func typical() {
        #expect(StepStride(walking: true).metresPerStep(at: 110) == 0.72)
        #expect(StepStride(walking: false).metresPerStep(at: 165) == 1.05)
        #expect(!StepStride(walking: true).isLearned)
    }

    @Test("stride is fitted against cadence: faster steps, longer stride")
    func fitted() {
        var stride = StepStride(walking: false)
        // 150 spm → 0.9 m, 170 spm → 1.1 m, 190 spm → 1.3 m.
        let stretches = (0..<12).map { index in
            let cadence = 150 + Double(index % 3) * 20
            return Stretch(stepsPerMinute: cadence, metresPerStep: 0.9 + (cadence - 150) / 100)
        }
        stride.learn(stretches)
        #expect(stride.isLearned)
        #expect(abs(stride.metresPerStep(at: 160) - 1.0) < 0.001)
        #expect(abs(stride.metresPerStep(at: 180) - 1.2) < 0.001)
    }

    @Test("one steady cadence gives its mean stride at any cadence")
    func steady() {
        var stride = StepStride(walking: true)
        stride.learn(Array(repeating: Stretch(stepsPerMinute: 112, metresPerStep: 0.75), count: 10))
        #expect(abs(stride.metresPerStep(at: 130) - 0.75) < 0.001)
    }

    @Test("stretches no person could take are left out")
    func implausible() {
        var stride = StepStride(walking: true)
        stride.learn([Stretch(stepsPerMinute: 400, metresPerStep: 0.7), Stretch(stepsPerMinute: 110, metresPerStep: 9)])
        #expect(stride.metresPerStep(at: 110) == 0.72)
    }

    @Test("newer stretches outweigh old ones once memory is full")
    func fades() {
        var stride = StepStride(walking: true)
        stride.learn(Array(repeating: Stretch(stepsPerMinute: 110, metresPerStep: 0.6), count: 200))
        stride.learn(Array(repeating: Stretch(stepsPerMinute: 110, metresPerStep: 0.8), count: 200))
        #expect(stride.metresPerStep(at: 110) > 0.75)
    }
}
