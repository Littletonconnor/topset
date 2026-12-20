import Testing

@testable import Training

@Suite("Run splits")
struct RunSplitterTests {
    typealias Distance = RunSplitter.Distance

    @Test("even samples make whole splits and a short last one")
    func wholeAndLast() {
        // 2.5 km over 750 s at an even 300 s per km, in 100 m samples.
        let samples = (0..<25).map { Distance(start: Double($0) * 30, end: Double($0 + 1) * 30, metres: 100) }
        let splits = RunSplitter.splits(samples, beats: [], unitMetres: 1000)
        #expect(splits.map(\.seconds) == [300, 300, 150])
        #expect(splits.map(\.metres).map { ($0 * 10).rounded() / 10 } == [1000, 1000, 500])
        #expect(splits.allSatisfy { $0.avgBpm == nil })
    }

    @Test("a sample across a split's end is shared by time")
    func sharedSample() {
        let samples = [Distance(start: 0, end: 400, metres: 800), Distance(start: 400, end: 800, metres: 800)]
        let splits = RunSplitter.splits(samples, beats: [], unitMetres: 1000)
        #expect(splits.first?.seconds == 500)
        #expect(splits.count == 2)
    }

    @Test("heart rate averages the readings inside each split")
    func heartRate() {
        let samples = [Distance(start: 0, end: 600, metres: 2000)]
        let beats = [
            RunSplitter.Beat(at: 10, bpm: 140), RunSplitter.Beat(at: 200, bpm: 150),
            RunSplitter.Beat(at: 400, bpm: 160),
        ]
        let splits = RunSplitter.splits(samples, beats: beats, unitMetres: 1000)
        #expect(splits.map(\.avgBpm) == [145, 160])
    }

    @Test("a few metres past the last split make no split of their own")
    func crumbs() {
        let samples = [Distance(start: 0, end: 305, metres: 1005)]
        #expect(RunSplitter.splits(samples, beats: [], unitMetres: 1000).count == 1)
    }

    @Test("runs are the catalog's run exercises")
    func runs() {
        #expect(RunExercises.isRun("outdoor-run"))
        #expect(!RunExercises.isRun("rowing-machine"))
        #expect(RunExercises.isWalk("hike"))
        #expect(!RunExercises.isWalk("outdoor-run"))
        #expect(!RunExercises.isRun("treadmill-walk"))
        #expect(RunExercises.logged(walking: true, treadmill: true) == "treadmill-walk")
        #expect(RunExercises.logged(walking: false, treadmill: false) == "outdoor-run")
    }
}
