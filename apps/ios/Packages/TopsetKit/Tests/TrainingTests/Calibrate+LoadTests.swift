import Testing

@testable import Training

// The simulated edge-case lifters' first numbers: each lift's calibration as
// it finds its weight, and the working load that asks for, Swift against
// TypeScript. The recording is loaded by DoubleProgressionTests.
@Suite("Simulated edge-case lifters' first numbers, Swift against TypeScript")
struct CalibrateLoadTests {
    @Test("every lift's first numbers match: its calibration and the load it asks for")
    func calibrations() throws {
        let document = try #require(DoubleProgressionTests.document)
        var misses: [String] = []
        for testCase in document.calibration {
            let lifter = lifterOf(testCase.name)
            let histories = testCase.sessions.reduce(into: [String: [Exposure]]()) { all, entry in
                all[entry.key] = document.history(lifter, entry.key, entry.value)
            }
            let found = Calibrate.many(
                [testCase.id], context: CalibrationContext(lifter: testCase.lifter, asOf: testCase.asOf),
                histories: histories, exercise: { document.exercises[$0] })
            let calibration = try #require(found[testCase.id], "\(testCase.name)")
            let exercise = try #require(document.exercises[testCase.id])
            let load = Calibrate.load(
                calibration, target: (testCase.target.reps, testCase.target.rpe), exercise: exercise,
                gym: document.gym(testCase.gym))
            if calibration != testCase.expected.calibration || load != testCase.expected.loadLb {
                misses.append(
                    "\(testCase.name): Swift \(calibration) \(load), TypeScript \(testCase.expected.calibration) "
                        + "\(testCase.expected.loadLb)")
            }
        }
        #expect(misses.isEmpty, DoubleProgressionTests.report(misses))
    }
}
