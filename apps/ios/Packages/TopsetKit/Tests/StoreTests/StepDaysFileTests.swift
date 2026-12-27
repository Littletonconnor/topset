import Foundation
import Testing

@testable import Store

@Suite("Steps kept on the phone")
struct StepDaysFileTests {
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)

    @Test("later days join the ones kept, and a day read again replaces itself")
    func keeps() async {
        let file = StepDaysFile(folder: folder)
        #expect(await file.load().isEmpty)
        await file.keep(["2026-12-20": 8000, "2026-12-21": 2000])
        await file.keep(["2026-12-21": 9000, "2026-12-22": 100])
        #expect(await file.load() == ["2026-12-20": 8000, "2026-12-21": 9000, "2026-12-22": 100])
        file.remove()
        #expect(await file.load().isEmpty)
        file.remove()
    }
}
