import Foundation
import Testing

@testable import AppFeature
@testable import Store

@MainActor
@Suite("SlowWatch")
struct SlowWatchTests {
    @Test("what is on top is the screen a freeze is named after")
    func top() {
        let watch = SlowWatch()
        #expect(watch.visit == nil)
        watch.look(at: .init(tab: "home"))
        #expect(watch.visit?.screen == "home")
        watch.opened("friends")
        #expect(watch.visit?.screen == "friends")
        watch.look(at: .init(tab: "home", over: "workout"))
        #expect(watch.visit?.screen == "workout")
        watch.look(at: .init(tab: "home"))
        #expect(watch.visit?.screen == "friends")
    }

    @Test("going back names the page below, whichever of the two speaks first")
    func back() {
        let watch = SlowWatch()
        watch.look(at: .init(tab: "home"))
        watch.opened("friends")
        watch.opened("friend")
        watch.opened("friends")
        watch.closed("friend")
        #expect(watch.visit?.screen == "friends")
        watch.closed("friends")
        #expect(watch.visit?.screen == "home")
    }

    @Test("nothing counts while the app is out of sight")
    func away() {
        let watch = SlowWatch()
        watch.look(at: .init(tab: "home"))
        watch.lookAway()
        watch.took(900)
        watch.opened("friends")
        #expect(watch.visit == nil)
        watch.look(at: .init(tab: "home"))
        #expect(watch.visit?.longestMs == 0)
    }

    @Test("a screen's log says how late its frames were for each second on it")
    func summary() {
        let began = ContinuousClock.now
        var visit = ScreenVisit(screen: "home", began: began)
        for ms in [4, ScreenVisit.frame, ScreenVisit.frame + 10, ScreenVisit.frame + 50] { visit.add(ms) }
        let summary = visit.summary(at: began + .seconds(4))
        #expect(summary?["screen"] == .name("home"))
        #expect(summary?["seconds"] == .double(4))
        #expect(summary?["stutters"] == .int(1))
        #expect(summary?["late_ms_per_second"] == .double(15))
        #expect(summary?["longest_ms"] == .double(ScreenVisit.frame + 50))
    }

    @Test("a freeze says how long the screen had been up when it began, and reports made elsewhere know the screen")
    func freeze() {
        let began = ContinuousClock.now
        let freeze = ScreenVisit(screen: "calendar", began: began).freeze(of: 300, at: began + .milliseconds(2300))
        #expect(freeze.screen == "calendar" && freeze.ms == 300 && freeze.since == 2000)
        // One that began before the screen was named is that screen opening.
        #expect(ScreenVisit(screen: "calendar", began: began).freeze(of: 300, at: began).since == 0)
    }

    @Test("a screen only passed through sends nothing")
    func passing() {
        let began = ContinuousClock.now
        #expect(ScreenVisit(screen: "home", began: began).summary(at: began + .milliseconds(400)) == nil)
    }
}
