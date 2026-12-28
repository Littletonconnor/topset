import Store
import Testing

@testable import AppFeature

@MainActor
@Suite("The guide's pages")
struct GuidePageTests {
    @Test("opened from You there are five, and racing a friend comes last")
    func fromYou() {
        let pages = GuidePage.pages(mayBeNew: false, fixedWeights: false, hasAI: false, hasRace: true)
        #expect(pages == [.log, .rate, .weight, .swap, .race])
    }

    @Test("on the first day nobody has a friend to race yet")
    func firstDay() {
        #expect(
            GuidePage.pages(mayBeNew: false, fixedWeights: false, hasAI: false, hasRace: false) == [
                .log, .rate, .weight, .swap,
            ])
    }

    @Test("someone who may never have lifted sees how to do the lift before they log it")
    func beginner() {
        let pages = GuidePage.pages(mayBeNew: true, fixedWeights: false, hasAI: false, hasRace: false)
        #expect(pages == [.form, .log, .rate, .weight, .swap])
    }

    @Test("every plate's word fits on the plate")
    func plates() {
        for page in GuidePage.allCases { #expect(page.plate.count <= 10) }
    }

    @Test("a draft has a page only for someone who connected an AI")
    func connected() {
        #expect(GuidePage.pages(mayBeNew: false, fixedWeights: false, hasAI: true, hasRace: true).contains(.draft))
    }

    @Test("weights that never move have no page about going up")
    func fixed() {
        #expect(!GuidePage.pages(mayBeNew: false, fixedWeights: true, hasAI: false, hasRace: true).contains(.weight))
    }

    @Test("the set logged on the first page is the one rated on the second")
    func sharedWorkout() {
        #expect(GuidePage.form.scene(author: "") == GuidePage.log.scene(author: ""))
        #expect(GuidePage.log.scene(author: "") == GuidePage.rate.scene(author: ""))
    }
}
