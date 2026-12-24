import Testing

@testable import Training

@Suite("Late heart rate")
struct LateHeartTests {
    private func beats(_ pairs: [(Double, Double)]) -> [RunSplitter.Beat] {
        pairs.map { RunSplitter.Beat(at: $0.0, bpm: $0.1) }
    }

    @Test("averages only what was read during the run, whole and by split")
    func during() throws {
        let read = beats([(-5, 60), (10, 100), (50, 110), (70, 120), (100, 130), (130, 70), (90, 300)])
        let heart = try #require(LateHeart(beats: read, seconds: 120, splits: [60, 60]))
        #expect(heart.avgBpm == 115)
        #expect(heart.maxBpm == 130)
        #expect(heart.splits == [105, 125])
        #expect(heart.readings == 4)
    }

    @Test("a split with no reading stays empty, and a run with none gets nothing")
    func empty() throws {
        let heart = try #require(LateHeart(beats: beats([(10, 100)]), seconds: 120, splits: [60, 60]))
        #expect(heart.splits == [100, nil])
        #expect(LateHeart(beats: beats([(200, 100)]), seconds: 120, splits: []) == nil)
        #expect(LateHeart(beats: [], seconds: 120, splits: []) == nil)
    }

    @Test("with the lifter's zones it says how long was in each")
    func zones() throws {
        let read = beats([(0, 125), (60, 185)])
        let heart = try #require(LateHeart(beats: read, seconds: 120, splits: [], zones: HeartZones(maxBpm: 200)))
        #expect(heart.zoneSeconds == [0, 60, 0, 0, 60])
        #expect(try #require(LateHeart(beats: read, seconds: 120, splits: [])).zoneSeconds == nil)
    }

    @Test("a stray reading doesn't stand for a long run")
    func sparse() {
        let read = beats([(10, 100), (600, 110)])
        #expect(LateHeart(beats: read, seconds: 1800, splits: []) == nil)
        #expect(LateHeart(beats: read, seconds: 600, splits: []) != nil)
    }
}
