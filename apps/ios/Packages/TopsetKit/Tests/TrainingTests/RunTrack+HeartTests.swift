import Foundation
import Testing

@testable import Training

@Suite("Heart rate on the live screen")
struct RunTrackHeartTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("a watch's older reading still shows, with its age, and a repeat is dropped")
    func latest() {
        var track = RunTrack(startedAt: start, unitMetres: 1609.344)
        track.add(bpm: 120, at: start.addingTimeInterval(30))
        track.add(bpm: 150, at: start.addingTimeInterval(30))
        track.add(bpm: 125, at: start.addingTimeInterval(20))
        #expect(track.beats.count == 1)
        let latest = track.latestBpm(at: start.addingTimeInterval(210))
        #expect(latest?.bpm == 120)
        #expect(latest?.age == 180)
        #expect(track.latestBpm(at: start.addingTimeInterval(700)) == nil)
    }
}
