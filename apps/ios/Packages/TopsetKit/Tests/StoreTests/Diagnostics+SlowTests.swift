import Foundation
import Synchronization
import Testing

@testable import Store

// Part of the suite above it, because its tests share the one process-wide sink and run in turn.
extension DiagnosticsTests {
    @Test("what ran past its budget is a warning once per launch; every run is timed")
    func timing() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        for ms in [20.0, 80, 90] {
            Diagnostics.timing("test timed", area: "timing-test", Wait(ms: ms, budget: 50))
        }

        let issues = received.issues.withLock { $0.filter { $0.area == "timing-test" } }
        #expect(issues == [.init(area: "timing-test", kind: "Slow: test timed", code: nil, ms: 80, isWarning: true)])
        let notes = received.notes.withLock { $0.filter { $0.area == "timing-test" } }
        #expect(notes.map { $0.attributes["ms"] } == [.double(20), .double(80), .double(90)])
        // One search finds every slow moment, whatever it was.
        #expect(notes.map { $0.attributes["slow"] } == [false, true, true])
    }

    @Test("a slow wait names its longest step, once per launch whichever step it is")
    func slowStep() {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        for save in [70.0, 5] {
            Diagnostics.timing(
                "steps timed", area: "steps-test", Wait(ms: 80, budget: 50, steps: ["write": 10, "save": save]))
        }

        let issues = received.issues.withLock { $0.filter { $0.area == "steps-test" } }
        #expect(issues.map(\.detail) == ["save"])
        let notes = received.notes.withLock { $0.filter { $0.area == "steps-test" } }
        #expect(notes.map { $0.attributes["save_ms"] } == [.double(70), .double(5)])
        #expect(notes.first?.attributes["write_ms"] == .double(10))
    }

    @Test("a freeze is logged each time and raised once per launch for each screen, with how long it was")
    func freeze() async {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        for (screen, ms) in [("freeze-a", 300.0), ("freeze-a", 400), ("freeze-b", 500)] {
            await Diagnostics.froze(on: screen, ms: ms, hasOwnReport: false, settle: .zero)
        }

        let issues = received.issues.withLock { $0.filter { $0.area.hasPrefix("freeze-") } }
        #expect(
            issues == [
                .init(area: "freeze-a", kind: "Slow: screen froze", code: nil, ms: 300, isWarning: true),
                .init(area: "freeze-b", kind: "Slow: screen froze", code: nil, ms: 500, isWarning: true),
            ])
        let notes = received.notes.withLock { $0.filter { $0.message == "screen froze" } }
        #expect(notes.map { $0.attributes["ms"] } == [.double(300), .double(400), .double(500)])
        #expect(notes.allSatisfy { $0.attributes["slow"] == true })
    }

    @Test("a freeze a timed wait or the SDK already reported is logged and not raised again")
    func freezeToldOnce() async {
        let received = Received.installed()
        defer { Diagnostics.install(nil) }

        await Diagnostics.froze(on: "told-by-sdk", ms: 1200, hasOwnReport: true, settle: .zero)
        Diagnostics.timing("wait timed", area: "told-test", Wait(ms: 300, budget: 250))
        await Diagnostics.froze(on: "told-by-wait", ms: 300, hasOwnReport: false, settle: .zero)

        #expect(received.issues.withLock { $0.filter { $0.area.hasPrefix("told-by") } }.isEmpty)
        #expect(received.notes.withLock { $0.filter { $0.message == "screen froze" } }.count == 2)
    }

    @Test("a wait for the server is raised at the limit the budgets give it")
    func serverAnswer() throws {
        let file = URL(filePath: #filePath).pathComponents.prefix { $0 != "apps" }.joined(separator: "/")
        let data = try Data(contentsOf: URL(filePath: file.replacing("//", with: "/") + "/perf-budgets.json"))
        struct Budgets: Decodable {
            struct Row: Decodable {
                let id: String
                let limit: Double
            }
            let budgets: [Row]
        }
        let row = try JSONDecoder().decode(Budgets.self, from: data).budgets.first { $0.id == "server_answer" }
        #expect(row?.limit == Budget.answer)
    }
}
