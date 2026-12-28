import Testing

@testable import Logging

@MainActor
@Suite("LiveActivityLine")
struct LiveActivityLineTests {
    @Test("jobs run one at a time in the order they were added, and adding one runs none of it")
    func inOrder() async {
        let line = JobLine()
        var steps: [String] = []
        for name in ["start", "update", "end"] {
            line.add {
                steps.append("\(name) began")
                for _ in 0..<5 { await Task.yield() }
                steps.append("\(name) done")
            }
        }
        #expect(steps.isEmpty)
        await line.finished()
        #expect(steps == ["start began", "start done", "update began", "update done", "end began", "end done"])
    }
}
