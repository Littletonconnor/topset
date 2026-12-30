import Foundation
import XCTest

/// Signing in and out, and what the phone and the account each hold.
extension MonthPhone {
    /// Signs in with an email code, from Welcome or a sign-in sheet. False when no code page ever showed.
    func signIn(as email: String) -> Bool {
        guard tap("Continue with email") else { return false }
        enter(email)
        return sendCode()
    }

    /// Sends the code to the email typed, and types it.
    func sendCode() -> Bool {
        // The button wakes once the email is in the field, which has taken a busy Mac longer than a tap waits.
        tap("Send code", within: 30)
        // A busy Mac's first request can take longer than the app waits; a person tries again.
        for _ in 0..<3 where !waitFor("Enter the 6-digit code", optional: true) { tap("Try again", optional: true) }
        guard waitFor("Enter the 6-digit code", within: 1) else { return false }
        Launch.settle(1.5)
        enter("123456")
        return true
    }

    /// You › Account.
    func openAccount() {
        goTo("You")
        guard let row = find({ $0.label.hasPrefix("Account") }) else {
            return problem("You has no Account row", keeping: "no-account-row")
        }
        press(row)
    }

    /// Signs out from You › Account, once everything has reached the account. False when it couldn't.
    func signOut() -> Bool {
        openAccount()
        guard let button = find({ $0.label.hasPrefix("Sign out") }) else {
            problem("Account has no Sign out", keeping: "no-sign-out")
            return false
        }
        press(button)
        guard waitFor("Everything has reached your account", within: 60) else { return false }
        keep("sign-out-asks")
        tap("Sign out")
        return waitFor("Continue with email")
    }

    /// What an answer about the phone or an account counts.
    struct Holds: Decodable, Equatable {
        let workouts: Int
        let sets: Int
        var running: Int?
        var doubted: Int?
        var lifts: [Lift]?
        var programs: [Program]?
        var names: [Name]?

        struct Lift: Decodable, Equatable {
            let id: String
            let best: Double?
            let next: Double?
        }

        struct Program: Decodable, Equatable {
            let name: String
            let status: String
        }

        struct Name: Decodable, Equatable { let name: String }
    }

    /// Everything saved on this phone, read from its database.
    func onPhone() -> Holds? { holds("phone") }

    /// Asks the server something that answers with what an account or the phone holds.
    func holds(_ question: String) -> Holds? {
        let answer = server(question)
        guard let holds = try? JSONDecoder().decode(Holds.self, from: Data(answer.utf8)) else {
            problem("“\(question)” got \(answer.prefix(300))", keeping: "no-answer")
            return nil
        }
        return holds
    }

    /// Waits for the phone to hold exactly the workouts and sets the account does.
    func waitForAll(of name: String, within seconds: Double = 240) {
        let start = Date()
        var phone: Holds?
        guard let account = holds("account \(name)") else { return }
        repeat {
            phone = onPhone()
            if phone?.workouts == account.workouts, phone?.sets == account.sets {
                return log("\(name): \(account.workouts) workouts and \(account.sets) sets on both")
            }
            Launch.settle(3)
        } while Date().timeIntervalSince(start) < seconds
        problem(
            "\(name)’s account has \(account.workouts) workouts and \(account.sets) sets, the phone \(phone?.workouts ?? 0) and \(phone?.sets ?? 0)",
            keeping: "not-all-here")
    }

    /// Plays one check and logs whether anything went wrong in it. After one that failed, the next starts on an
    /// emptied phone signed in as `lifter`, so one failure doesn't fail the rest.
    func check(_ name: String, as lifter: String, _ play: () -> Void) {
        let before = problems.count
        log("— \(name)")
        if startsOver {
            startsOver = false
            leave()
            app.terminate()
            launch(fresh: true)
            if signIn(as: "\(lifter)@example.com") {
                waitForAll(of: lifter)
                goTo("Today")
            }
        }
        play()
        keep("end")
        log("CHECK \(problems.count == before ? "passed" : "FAILED"): \(name)")
        startsOver = problems.count > before
    }

    /// While on, nothing more can be written to the phone, as when it is full.
    func fill(_ isFull: Bool) {
        let file = folder.appending(path: "full")
        if isFull { try? Data().write(to: file) } else { try? FileManager.default.removeItem(at: file) }
        log(isFull ? "phone full" : "space again")
        Launch.settle(1)
    }

    /// Save workouts to Health comes up once, after the first workout, and has no button but Continue: a swipe down
    /// puts it away, as a lifter who isn't ready would.
    func putAwayHealth() {
        guard look().says("Topset saves") else { return }
        keep("health")
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        Launch.settle(1)
    }
}
