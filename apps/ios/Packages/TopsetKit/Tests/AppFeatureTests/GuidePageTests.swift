import Testing

@testable import AppFeature

@MainActor
@Suite("The guide's pages")
struct GuidePageTests {
    @Test("everyone gets six, and Today comes last")
    func everyone() {
        let pages = GuidePage.pages(fixedWeights: false, hasAI: false, replaying: false)
        #expect(pages == [.log, .rate, .weight, .swap, .challenge, .today])
    }

    @Test("a draft has a page only for someone who connected an AI")
    func connected() {
        #expect(GuidePage.pages(fixedWeights: false, hasAI: true, replaying: false).contains(.draft))
    }

    @Test("weights that never move have no page about going up")
    func fixed() {
        #expect(!GuidePage.pages(fixedWeights: true, hasAI: false, replaying: false).contains(.weight))
    }

    @Test("opened again from You, it leaves Today out")
    func replaying() {
        #expect(GuidePage.pages(fixedWeights: false, hasAI: false, replaying: true).last == .challenge)
    }

    @Test("the set logged on the first page is the one rated on the second")
    func sharedWorkout() {
        #expect(GuidePage.log.scene(author: "") == GuidePage.rate.scene(author: ""))
        #expect(GuidePage.today.scene(author: "") == nil)
    }
}
