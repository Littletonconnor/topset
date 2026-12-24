import Foundation
import Testing

@testable import Training

/// Edge-case lifters (packages/training/test/simEdgeLifters.ts) train a year in
/// the TypeScript simulation, which records every call into the training math
/// with its answer; this suite replays each call through the Swift port, which
/// the phone runs, and fails on the first number that differs. The recording is
/// written before the tests run (scripts/xcode.sh and scripts/linux.sh), so it
/// always matches the TypeScript on the same commit. Reasons are compared for
/// pound lifters: the Swift port writes them in the app's one shared unit,
/// which a test running beside others can't switch.
@Suite("Simulated edge-case lifters, Swift against TypeScript")
struct DoubleProgressionTests {
    typealias Document = NextTargetInputTests.Document

    static let loaded = load()
    static let document = try? loaded.get()

    static func load() -> Result<Document, FixtureError> {
        let root = URL(filePath: #filePath).resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()  // apps/ios
        let url = root.appending(path: "build/sim-lifters.json")
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return .success(try decoder.decode(Document.self, from: Data(contentsOf: url)))
        } catch {
            let hint = "write it with: node packages/training/test/writeSimLifters.ts apps/ios/build/sim-lifters.json"
            return .failure(FixtureError(file: "sim-lifters", reason: "\(error); \(hint)"))
        }
    }

    /// Each case that differs, as "name: Swift … TypeScript …", the first few only.
    static func report(_ misses: [String]) -> Comment {
        let first = misses.prefix(8).joined(separator: "\n")
        return "\(misses.count) differ:\n\(first)"
    }

    @Test("the recording loads and has every kind of call")
    func recordingLoads() throws {
        let document = try Self.loaded.get()
        #expect(document.lifters.count >= 10)
        #expect(document.nextTarget.count > 1000)
        #expect(document.calibration.count > 100)
    }

    @Test("the next target after every workout matches")
    func nextTargets() throws {
        let document = try #require(Self.document)
        var misses: [String] = []
        for testCase in document.nextTarget {
            var result = nextTarget(try testCase.model(in: document))
            var expected = testCase.expected.model(reps: testCase.input.prescription.reps)
            if document.unit(testCase.lifter) != .pounds {
                result.because = ""
                expected.because = ""
            }
            if result != expected {
                misses.append("\(testCase.name): Swift \(result), TypeScript \(expected)")
            }
        }
        #expect(misses.isEmpty, Self.report(misses))
    }

    @Test("every in-workout change to the next set matches")
    func setToSet() throws {
        let document = try #require(Self.document)
        let misses = document.setToSet.compactMap { testCase -> String? in
            let input = testCase.input
            let load = InSession.nextSetLoad(
                after: input.set, target: (input.target.reps, input.target.rpe),
                progress: InSession.Progress(
                    loadLb: input.loadLb, first: input.first, learning: input.learning,
                    adjustments: input.adjustments, settled: input.settled, ratingOffset: 0),
                kit: document.kit(testCase.kit))
            let words = document.unit(lifterOf(testCase.name)) == .pounds
            let expected = testCase.expected
            let same = load.loadLb == expected.loadLb && load.reps == expected.reps
            guard same, !words || load.because == expected.because else {
                return "\(testCase.name): Swift \(load), TypeScript \(expected)"
            }
            return nil
        }
        #expect(misses.isEmpty, Self.report(misses))
    }

    @Test("every start after a break matches")
    func layoffs() throws {
        let document = try #require(Self.document)
        let misses = document.layoff.compactMap { testCase -> String? in
            let load = SessionStart.afterLayoff(
                testCase.loadLb, dates: (testCase.dates.last, testCase.dates.today), age: testCase.dates.age,
                kit: document.kit(testCase.kit))
            return Self.differs(testCase.name, load, testCase.expected, in: document)
        }
        #expect(misses.isEmpty, Self.report(misses))
    }

    @Test("every lighter-day offer after a heavy first set matches")
    func offDays() throws {
        let document = try #require(Self.document)
        let misses = document.offDay.compactMap { testCase -> String? in
            let offer = SessionStart.offDayOffer(
                plannedLb: testCase.lift.plannedLb, e1rmLb: testCase.lift.e1rmLb, firstSet: testCase.firstSet,
                kit: document.kit(testCase.kit))
            return Self.differs(testCase.name, offer, testCase.expected, in: document)
        }
        #expect(misses.isEmpty, Self.report(misses))
    }

    @Test("every warm-up ramp matches")
    func warmUps() throws {
        let document = try #require(Self.document)
        let misses = document.warmups.compactMap { testCase -> String? in
            let input = WarmUps.Input(
                workingLb: testCase.workingLb, reps: testCase.reps, loadingType: testCase.loadingType,
                tracking: testCase.tracking, mechanic: testCase.mechanic, fromFloor: testCase.fromFloor,
                warm: testCase.warm, calibrating: testCase.calibrating)
            let sets = WarmUps.sets(input, gym: document.gym(testCase.gym))
            return sets == testCase.expected ? nil : "\(testCase.name): Swift \(sets), TypeScript \(testCase.expected)"
        }
        #expect(misses.isEmpty, Self.report(misses))
    }

    /// A miss when the loads differ, or the reasons do for a pound lifter.
    static func differs(
        _ name: String, _ swift: InSession.Load?, _ typeScript: InSession.Load?, in document: Document
    ) -> String? {
        let words = document.unit(lifterOf(name)) == .pounds
        let same = swift?.loadLb == typeScript?.loadLb && (!words || swift?.because == typeScript?.because)
        return same ? nil : "\(name): Swift \(String(describing: swift)), TypeScript \(String(describing: typeScript))"
    }
}

extension NextTargetInputTests.Document {
    func kit(_ kit: NextTargetInputTests.Kit) -> InSession.Kit {
        InSession.Kit(kit.loadingType, gym(kit.gym), assisted: kit.assisted)
    }
}
