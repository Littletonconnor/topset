import Foundation
import Testing

@testable import Store

@MainActor
@Suite("How far the first-day guide has got")
struct GuideProgressTests {
    private let progress: GuideProgress

    init() throws {
        progress = GuideProgress(defaults: try #require(UserDefaults(suiteName: "guide-\(UUID().uuidString)")))
    }

    @Test("it opens as setup ends and reopens on the page it was closed on")
    func resumes() {
        #expect(progress.page == nil)
        #expect(progress.begin(on: "log", then: "home"))
        progress.turn(to: "swap")
        #expect(progress.page == "swap")
        #expect(progress.next == "home")
    }

    @Test("finished or skipped, it never opens again on this phone")
    func once() {
        #expect(progress.begin(on: "log", then: "home"))
        progress.end()
        #expect(progress.page == nil)
        #expect(progress.next == nil)
        #expect(!progress.begin(on: "log", then: "home"))
    }

    @Test("someone who already uses Topset doesn't get it by going through setup again")
    func seen() {
        progress.markSeen()
        #expect(!progress.begin(on: "log", then: "home"))
        #expect(progress.page == nil)
    }

    @Test("once the account leaves the phone, the next person gets it")
    func forgets() {
        #expect(progress.begin(on: "log", then: "home"))
        progress.forget()
        #expect(progress.page == nil)
        #expect(progress.begin(on: "log", then: "home"))
    }
}
