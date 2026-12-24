import Testing

@testable import Training

@Suite("Your four kinds of cardio")
struct CardioChoicesTests {
    @Test("they start as the runs and walks, with every other kind below")
    func first() {
        let choices = CardioChoices()
        #expect(choices.tiles == [.outdoorRun, .outdoorWalk, .treadmillRun, .treadmillWalk])
        #expect(choices.last == nil)
        #expect(choices.others.map(\.group) == CardioActivity.Group.allCases)
        #expect(choices.others.first?.kinds == [.hike])
        #expect(choices.others.flatMap(\.kinds).count == 14)
    }

    @Test("a new kind takes the place of the one left longest, and the rest stay put")
    func replaces() {
        var choices = CardioChoices(last: .outdoorWalk)
        choices.choose(.spinClass)
        #expect(choices.tiles == [.outdoorRun, .outdoorWalk, .treadmillRun, .spinClass])
        choices.choose(.rower)
        #expect(choices.tiles == [.outdoorRun, .outdoorWalk, .rower, .spinClass])
        choices.choose(.outdoorRun)
        choices.choose(.boxing)
        #expect(choices.tiles == [.outdoorRun, .boxing, .rower, .spinClass])
        #expect(choices.last == .boxing)
    }

    @Test("the Train tab's two are the last two done, in places that hold still")
    func latestTwo() {
        var choices = CardioChoices()
        #expect(choices.latestTwo == [.outdoorRun, .outdoorWalk])
        choices.choose(.spinClass)
        #expect(choices.latestTwo == [.outdoorRun, .spinClass])
        choices.choose(.outdoorWalk)
        #expect(choices.latestTwo == [.outdoorWalk, .spinClass])
        choices.choose(.spinClass)
        #expect(choices.latestTwo == [.outdoorWalk, .spinClass])
    }

    @Test("one already among the four only moves the outline")
    func again() {
        var choices = CardioChoices()
        choices.choose(.treadmillRun)
        #expect(choices.tiles == CardioChoices.first)
        #expect(choices.last == .treadmillRun)
    }
}
