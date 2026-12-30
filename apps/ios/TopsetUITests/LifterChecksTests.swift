import XCTest

/// Whether a lifter's training is always there: copies of the test lifters sign
/// out and in, move to a second phone, are signed out from outside, try the
/// wrong account, type a weight ten times too heavy, run out of space and bring
/// a friend, in the real app against the real server. What is on the phone is
/// read from its database and held against the account. A check that fails
/// doesn't stop the next, so one play names everything wrong.
/// `scripts/xcode.sh lifters` runs it, with the month's server and clock.
final class LifterChecksTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    @MainActor func testTrainingIsAlwaysThere() throws {
        let phone = try XCTUnwrap(MonthPhone(), "Run it with scripts/xcode.sh lifters")
        phone.signal = .good
        phone.go(to: 1, at: 17)
        for name in ["riley", "alex", "jordan"] { phone.log("\(name): \(phone.server("seed \(name)"))") }

        phone.launch(fresh: true)
        phone.check("A second phone", as: "jordan") { secondPhone(phone) }
        phone.check("Practice, start to end", as: "jordan") { practice(phone) }
        phone.check("The cardio sheet", as: "jordan") { cardio(phone) }
        phone.check("Today, end to end", as: "jordan") { today(phone) }
        phone.check("Signed out by itself", as: "jordan") { signedOutFromOutside(phone) }
        phone.check("The wrong account", as: "jordan") { wrongAccount(phone) }
        phone.check("An old workout from an AI", as: "jordan") { oldWorkout(phone) }
        phone.check("Sign out and back in", as: "jordan") { signOutAndIn(phone) }
        phone.check("One digit too many", as: "jordan") { tooHeavy(phone) }
        phone.check("Back in a workout after a minute", as: "riley") { backAfterAMinute(phone) }
        phone.check("No space left", as: "riley") { phoneFull(phone) }
        phone.check("One digit too many, left to the end", as: "riley") { tooHeavyAtTheEnd(phone) }
        phone.check("A friend’s link", as: "riley") { friendsLink(phone) }
        phone.check("The last program", as: "alex") { lastProgram(phone) }
        phone.check("Past challenges", as: "alex") { pastChallenges(phone) }
        if !phone.problems.isEmpty { XCTFail(phone.problems.joined(separator: "\n")) }
    }

    // MARK: Signing in

    /// Jordan's year on a phone that has never seen it.
    @MainActor private func secondPhone(_ phone: MonthPhone) {
        guard phone.signIn(as: "jordan@example.com") else { return }
        phone.waitForAll(of: "jordan")
        guard phone.goTo("Today") else { return }
        phone.keepPage("jordan-today")
    }

    /// Jordan's session is ended on the server, as when it is revoked.
    @MainActor private func signedOutFromOutside(_ phone: MonthPhone) {
        phone.log(phone.server("end jordan"))
        reopenFromNothing(phone)
        guard let ask = askedToSignIn(phone) else { return }
        phone.keep("sign-in-again")
        phone.waitForAll(of: "jordan")
        phone.press(ask)
        guard phone.signIn(as: "jordan@example.com") else { return }
        phone.goTo("Today", within: 20)
        Launch.settle(5)
        if phone.find({ $0.label.hasPrefix("Sign in again") }) != nil {
            phone.problem("Today still asks to sign in again", keeping: "still-asks")
        }
        phone.waitForAll(of: "jordan")
    }

    /// Alex signs in on Jordan's phone, and is refused; Jordan can still get in.
    @MainActor private func wrongAccount(_ phone: MonthPhone) {
        phone.log(phone.server("end jordan"))
        reopenFromNothing(phone)
        guard let ask = askedToSignIn(phone) else { return }
        phone.press(ask)
        guard phone.signIn(as: "alex@example.com") else { return }
        _ = phone.waitFor("a different account")
        phone.keep("refused")
        phone.waitForAll(of: "jordan")
        phone.tap("Change email")
        Launch.settle(1)
        phone.tap("Clear", within: 3)
        phone.enter("jordan@example.com")
        guard phone.sendCode() else { return }
        phone.goTo("Today", within: 20)
        phone.waitForAll(of: "jordan")
    }

    /// Today's card that asks for a new sign-in, scrolled into view: the workout comes first, so it starts below.
    /// Its button is part of the card, so the card is found by its words.
    @MainActor private func askedToSignIn(_ phone: MonthPhone) -> MonthScreen.Node? {
        for _ in 0..<4 {
            Launch.settle(6)
            for _ in 0..<4 {
                if let ask = phone.look().nodes.last(where: { $0.label.hasPrefix("Sign in again") }) {
                    return phone.uncovered(ask)
                }
                phone.scrollDown()
            }
            phone.scrollUp()
        }
        phone.problem("Today never asked to sign in again", keeping: "never-asked")
        return nil
    }

    // MARK: An AI

    /// An AI adds a workout from two months ago, then takes it away.
    @MainActor private func oldWorkout(_ phone: MonthPhone) {
        let best = { phone.onPhone()?.lifts?.first { $0.id == "landmine-press" }?.best }
        let before = best()
        phone.log(phone.server("old jordan"))
        reopenFromNothing(phone)
        phone.waitForAll(of: "jordan", within: 90)
        if phone.onPhone()?.names?.contains(.init(name: "Hotel gym")) != true {
            phone.problem("the AI’s old workout isn’t on the phone", keeping: "no-old-workout")
        }
        Launch.settle(5)
        if best() == nil { phone.problem("the old workout set no best", keeping: "no-old-best") }
        phone.goTo("History")
        phone.keepPage("history-with-it")
        // It was two months ago, so the lift wasn't last done today.
        if let row = phone.find({ $0.label.hasPrefix("Landmine Press") }) {
            if row.label.contains("Today") {
                phone.problem("History says the old workout was today", keeping: "old-workout-today")
            }
        } else {
            phone.problem("History doesn’t show the old workout’s lift", keeping: "no-old-lift")
        }
        phone.log(phone.server("takeBack jordan"))
        reopenFromNothing(phone)
        phone.waitForAll(of: "jordan", within: 90)
        Launch.settle(5)
        if best() != before { phone.problem("a best stayed from a deleted workout", keeping: "old-best-stays") }
        phone.goTo("History")
        phone.keepPage("history-without-it")
    }

    /// Alex's next program takes over; an AI asked about the last one gets Alex's seven weeks.
    @MainActor private func lastProgram(_ phone: MonthPhone) {
        let answer = phone.server("lastProgram alex")
        phone.log(answer)
        for words in ["Upper/Lower Hypertrophy", "\"to\":\"2027-01-10\"", "\"sessions_done\":23"]
        where !answer.contains(words) {
            phone.problem("the AI’s answer about the last program lacks \(words)", keeping: "last-program")
        }
    }

    /// iOS ends the app, and the lifter opens it again.
    @MainActor func reopenFromNothing(_ phone: MonthPhone) {
        phone.leave()
        phone.app.terminate()
        phone.launch()
    }
}
