import Foundation
import Testing

@testable import AppFeature

@MainActor
@Suite("LaunchWait")
struct LaunchWaitTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func launch(builtAfter built: TimeInterval, openedAfter opened: TimeInterval?) -> LaunchWait {
        let firstOpen = FirstOpen(launchedAt: start, openedAt: opened.map(start.addingTimeInterval))
        let wait = LaunchWait(firstOpen: firstOpen)
        wait.appBuilt(at: start.addingTimeInterval(built))
        return wait
    }

    @Test("counts from the app's first line to Today, once, a slow start included")
    func watched() {
        let wait = launch(builtAfter: 2, openedAfter: 2.1)
        #expect(wait.wait(endingAt: start.addingTimeInterval(2.5)) == 2500)
        #expect(wait.wait(endingAt: start.addingTimeInterval(9)) == nil)
    }

    @Test("a launch says how long the app, iOS, the tabs, Today and drawing it each took")
    func steps() {
        let steps = launch(builtAfter: 0.25, openedAfter: 0.5)
            .steps(endingAt: start.addingTimeInterval(1), ready: start.addingTimeInterval(0.875), took: 250)
        #expect(steps.map { "\($0.key)" } == ["app", "system", "tabs", "today", "drawn"])
        #expect(steps.map(\.value) == [250, 250, 125, 250, 125])
    }

    @Test("a launch nobody saw is not a wait, opened later or never")
    func unseen() {
        let never = launch(builtAfter: 0.1, openedAfter: nil)
        never.leave()
        #expect(never.wait(endingAt: start.addingTimeInterval(3)) == nil)
        #expect(launch(builtAfter: 0.1, openedAfter: 80).wait(endingAt: start.addingTimeInterval(80.2)) == nil)
    }

    @Test("a lifter who went elsewhere before Today was ready no longer waits for it")
    func elsewhere() {
        let left = launch(builtAfter: 0.1, openedAfter: 0.1)
        left.leave()
        #expect(left.wait(endingAt: start.addingTimeInterval(60)) == nil)
        let setup = launch(builtAfter: 0.1, openedAfter: 0.1)
        setup.forget()
        #expect(setup.wait(endingAt: start.addingTimeInterval(120)) == nil)
    }

    @Test("other work goes ahead once Today is up, and after a while on a launch nobody watches")
    func over() async {
        let watched = launch(builtAfter: 0.1, openedAfter: 0.1)
        var went = false
        let work = Task {
            await watched.over()
            went = true
        }
        await Task.yield()
        #expect(!went)
        _ = watched.wait(endingAt: start.addingTimeInterval(1))
        await work.value
        #expect(went)
        await watched.over()
        let unseen = LaunchWait(firstOpen: FirstOpen(launchedAt: start, openedAt: nil), patience: .milliseconds(10))
        await unseen.over()
    }
}
