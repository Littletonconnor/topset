import Store
import Testing

@testable import Programs

@Suite("A weekly cardio target in words")
struct CardioTargetTextTests {
    @Test("on the way: what is left, how far, and the days to do it in")
    func onTheWay() {
        let text = CardioTargetText(CardioTargetWeek(minutes: 62, daysLeft: 3), target: 90)
        #expect(text.title == "28 min to go")
        #expect(text.progress == "62 of 90 min this week")
        #expect(text.progressAndDays == "62 of 90 min · 3 days left")
        let sunday = CardioTargetText(CardioTargetWeek(minutes: 62, daysLeft: 1), target: 90)
        #expect(sunday.progressAndDays == "62 of 90 min · last day")
    }

    @Test("there or past it: you made it, with all the minutes counted")
    func reached() {
        let text = CardioTargetText(CardioTargetWeek(minutes: 104, daysLeft: 3), target: 90)
        #expect(text.title == "You made it")
        #expect(text.progressAndDays == "104 of 90 min this week")
    }
}
