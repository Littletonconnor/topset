import Foundation
import Testing

@testable import Training

@Suite("Run journal")
struct RunJournalTests {
    let start = Date(timeIntervalSinceReferenceDate: 788_918_400.5)

    private func header(treadmill: Bool = false) -> RunJournal.Header {
        .init(startedAt: start, activity: treadmill ? .treadmillWalk : .outdoorRun, unitMetres: 1000)
    }

    /// Ten minutes outside at about 3.3 m/s, with a pause, a pulse and steps.
    private func outdoorEvents() -> [RunEvent] {
        var events: [RunEvent] = []
        for second in 0..<600 {
            let at = start.addingTimeInterval(Double(second))
            events.append(
                .fix(
                    .init(
                        at: at, latitude: 40 + Double(second) * 0.000_03, longitude: -74, accuracy: 5,
                        altitude: 10 + Double(second % 90) / 10)))
            if second % 5 == 0 { events.append(.beat(bpm: 140 + Double(second % 7), at: at)) }
            if second % 3 == 0 { events.append(.steps(total: second * 3, phoneMetres: nil, at: at)) }
            if second == 200 { events.append(.pause(at)) }
            if second == 230 { events.append(.resume(at)) }
        }
        return events
    }

    private func text(_ events: [RunEvent], treadmill: Bool = false) -> String {
        ([header(treadmill: treadmill).line] + events.map(\.line)).joined(separator: "\n") + "\n"
    }

    @Test("a run played back is the run that was tracked, to the metre and the second")
    func replay() throws {
        let events = outdoorEvents()
        var live = RunTrack(startedAt: start, unitMetres: 1000)
        for event in events { live.apply(event) }
        let journal = try #require(RunJournal(text(events), stride: nil))
        let now = start.addingTimeInterval(700)
        #expect(journal.header == header())
        #expect(journal.track.metres == live.metres && live.metres > 1500)
        #expect(journal.track.seconds(at: now) == live.seconds(at: now))
        #expect(journal.track.climb == live.climb)
        #expect(journal.track.route == live.route && live.route.count == 2)
        #expect(journal.track.splits(unitMetres: 1000) == live.splits(unitMetres: 1000))
        #expect(journal.track.avgBpm == live.avgBpm)
        #expect(journal.track.steps == live.steps)
        #expect(journal.track.splitsDone == 1)
        #expect(journal.lastAt == start.addingTimeInterval(599))
    }

    @Test("a last line cut short by the crash loses only itself, and what follows still counts")
    func cutShort() throws {
        let first = text([.steps(total: 100, phoneMetres: 80, at: start.addingTimeInterval(60))], treadmill: true)
        let cut = first + "s 7889185"
        #expect(try #require(RunJournal(cut, stride: StepStride(walking: true))).track.metres == 80)
        let more = cut + "\n" + RunEvent.steps(total: 200, phoneMetres: 160, at: start.addingTimeInterval(120)).line
        #expect(try #require(RunJournal(more, stride: StepStride(walking: true))).track.metres == 160)
    }

    @Test("every kind comes back as itself, and a run from before there were kinds still reads")
    func kinds() throws {
        for activity in CardioActivity.allCases {
            let header = RunJournal.Header(startedAt: start, activity: activity, unitMetres: 1000)
            #expect(RunJournal.Header(header.line) == header)
        }
        let old = [
            ("run outdoor", CardioActivity.outdoorRun), ("run indoor", .treadmillRun), ("walk outdoor", .outdoorWalk),
            ("walk indoor", .treadmillWalk),
        ]
        for (words, activity) in old {
            #expect(RunJournal.Header("topset-run 1 1.0 \(words) 1000.0")?.activity == activity)
        }
    }

    @Test("a header alone is a run just started; anything else is no run")
    func headers() throws {
        let journal = try #require(RunJournal(header().line, stride: nil))
        #expect(journal.lastAt == start && journal.track.metres == 0)
        for text in ["", "topset-run 2 1.0 run outdoor 1000.0", "topset-run 1 1.0 run outdoor", "f 1 2 3 4 5"] {
            #expect(RunJournal(text, stride: nil) == nil)
        }
    }
}
