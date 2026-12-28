import Testing
import Training

@testable import AppFeature

@MainActor
@Suite("What the guide's card says")
struct GuideScriptTests {
    private let script = GuideScript(countsRepsLeft: false)

    @Test("a lifter in their first year never reads RPE")
    func repsLeft() {
        let first = GuideScript(countsRepsLeft: true)
        let ratings: [GuideScript.Rating] =
            [.waiting, .keypad] + [6, 7, 8, 9, 10].map { .rated(rpe: $0, fromLb: 135, toLb: 135) }
        for rating in ratings {
            let words = first.rate(rating)
            #expect(!words.title.contains("RPE") && !words.text.contains("RPE"))
        }
        #expect(script.rate(.waiting).text.contains("Add RPE"))
    }

    @Test("how to do a lift says where it is, how to read it, then when")
    func form() {
        #expect(script.form(isOpen: false, wasRead: false).text.contains("How to do it"))
        #expect(script.form(isOpen: true, wasRead: true).title.contains("cues"))
        #expect(script.form(isOpen: false, wasRead: true).text.contains("first set"))
    }

    @Test("a rating that moves the next weight says which way and to what")
    func moves() {
        let up = script.rate(.rated(rpe: 6, fromLb: 135, toLb: 140))
        #expect(up.title.contains("up"))
        #expect(up.text.contains(loadLabel(140)))
        let down = script.rate(.rated(rpe: 10, fromLb: 135, toLb: 130))
        #expect(down.title.contains("down"))
        #expect(down.text.contains(loadLabel(130)))
    }

    @Test("the next weight's card says how much it went up, and nothing it didn't")
    func nextWeight() {
        #expect(script.weight(change: 5, sawReason: false).text.contains(loadLabel(5)))
        #expect(!script.weight(change: nil, sawReason: false).text.contains("goes up"))
    }

    @Test("a swap for today says the bench is back, and one from now on says where to undo it")
    func swaps() {
        #expect(script.swap(.swapped(.eachHand(50), fromNowOn: false)).text.contains("back next time"))
        #expect(script.swap(.swapped(.weight, fromNowOn: true)).text.contains("Train"))
    }
}
