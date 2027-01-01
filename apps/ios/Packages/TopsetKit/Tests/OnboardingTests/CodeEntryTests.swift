import Foundation
import Testing

@testable import Onboarding

@MainActor
@Suite("Code entry")
struct CodeEntryTests {
    @Test("a pasted code with a space or dash keeps only its digits")
    func paste() {
        #expect(CodeEntry("418 207").digits == "418207")
        #expect(CodeEntry("418-207").digits == "418207")
    }

    @Test("it stops at six digits and is complete there")
    func six() {
        let entry = CodeEntry("4182079")
        #expect(entry.digits == "418207")
        #expect(entry.isComplete)
        #expect(!CodeEntry("41820").isComplete)
    }

    @Test("once codes are long it waits for eight")
    func eight() {
        #expect(!CodeEntry("418207", isLong: true).isComplete)
        #expect(CodeEntry("4182 0799", isLong: true).isComplete)
    }

    @Test("eight digits at once are a long code, before the phone hears codes got longer")
    func pastedEight() {
        let entry = CodeEntry("41820799")
        #expect(entry.length == 8)
        #expect(entry.isComplete)
    }

    @Test("letters and full-width digits are dropped")
    func onlyASCIIDigits() {
        #expect(CodeEntry("4a1８8").digits == "418")
    }

    @Test("each box shows its digit, and empty boxes show nothing")
    func boxes() {
        let entry = CodeEntry("418")
        #expect(entry.digit(at: 0) == "4")
        #expect(entry.digit(at: 2) == "8")
        #expect(entry.digit(at: 3) == nil)
        #expect(entry.digit(at: -1) == nil)
    }
}

@MainActor
@Suite("Resend clock")
struct ResendClockTests {
    @Test("a new code waits a minute, counted in whole seconds")
    func countdown() {
        let sent = Date(timeIntervalSinceReferenceDate: 0)
        #expect(ResendClock.secondsLeft(sentAt: sent, now: sent) == 60)
        #expect(ResendClock.secondsLeft(sentAt: sent, now: sent.addingTimeInterval(17.5)) == 43)
        #expect(ResendClock.secondsLeft(sentAt: sent, now: sent.addingTimeInterval(61)) == 0)
    }

    @Test("the countdown reads as minutes and seconds")
    func label() {
        #expect(ResendClock.label(42) == "0:42")
        #expect(ResendClock.label(60) == "1:00")
    }
}
