import Foundation
import Testing
import Training

@testable import Health

@Suite("Run in progress on the phone")
@MainActor
struct RunJournalFileTests {
    let url = FileManager.default.temporaryDirectory.appending(path: "run-\(UUID().uuidString)/run.txt")
    let start = Date(timeIntervalSinceReferenceDate: 788_918_400)

    private var header: RunJournal.Header {
        .init(startedAt: start, walking: true, treadmill: true, unitMetres: 1000)
    }

    private func steps(_ total: Int, _ second: Double) -> RunEvent {
        .steps(total: total, phoneMetres: Double(total) * 0.7, at: start.addingTimeInterval(second))
    }

    private func replayed(_ file: RunJournalFile) throws -> RunTrack {
        let text = try #require(file.text())
        return try #require(RunJournal(text, stride: StepStride(walking: true))).track
    }

    @Test("what one launch wrote, the next reads and goes on with")
    func acrossLaunches() throws {
        let first = RunJournalFile(url: url)
        #expect(!first.exists && first.header() == nil)
        first.begin(header)
        first.append(steps(100, 60))
        // The app is gone: nothing closed the file.
        let second = RunJournalFile(url: url)
        #expect(second.exists && second.header() == header)
        #expect(try replayed(second).steps == 100)
        second.goOn()
        second.append(steps(250, 150))
        #expect(try replayed(RunJournalFile(url: url)).steps == 250)
    }

    @Test("a saved or discarded run leaves nothing behind, and a late reading doesn't bring it back")
    func removed() {
        let file = RunJournalFile(url: url)
        file.begin(header)
        file.remove()
        file.append(steps(100, 60))
        #expect(!file.exists)
        file.remove()
    }

    @Test("a new run replaces the record of the last")
    func replaced() throws {
        let file = RunJournalFile(url: url)
        file.begin(header)
        file.append(steps(100, 60))
        file.begin(header)
        #expect(try replayed(file).steps == 0)
    }

    @Test("a file that isn't a run is cleared, not offered")
    func notARun() async throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("hello".utf8).write(to: url)
        let file = RunJournalFile(url: url)
        let back = await RunTracker.reopen(file)
        #expect(back == nil)
        #expect(!file.exists)
    }
}
