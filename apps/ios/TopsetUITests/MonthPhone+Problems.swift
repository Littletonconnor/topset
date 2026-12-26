import XCTest

/// What fails the month: a step that is not there, a tap that does nothing, and
/// a workout the server never got. Each is kept with a picture and the month
/// goes on, so one play names everything that is wrong.
extension MonthPhone {
    /// Notes a problem, and keeps the screen it was seen on.
    func problem(_ what: String, keeping name: String) {
        problems.append("day \(day): \(what)")
        log("PROBLEM day \(day): \(what)")
        keep(name)
    }

    /// Taps `node` and checks that the screen answered. A slow Mac gets a second look before it counts.
    func press(_ node: MonthScreen.Node, at point: CGPoint? = nil) {
        let before = look().picture
        tap(at: point ?? node.point)
        Launch.settle(0.9)
        // The tab that is open, or the choice that is made, has nothing to change.
        guard !node.isSelected, look().picture == before else { return }
        Launch.settle(2)
        guard look().picture == before else { return }
        problem("a tap on “\(node.label)” did nothing", keeping: "ignored-\(TourCamera.slug(node.label))")
    }

    /// Lets the phone send what it holds, then checks the server has every workout and run finished so far.
    func compareWithServer() {
        signal = .good
        leave()
        reopen()
        var held = ""
        for _ in 0..<4 {
            Launch.settle(8)
            held = server("held")
            if Self.count(held) >= saved { return log("server holds \(held)") }
        }
        log("server holds \(held)")
        problem("the server has \(Self.count(held)) of \(saved) workouts and runs", keeping: "not-sent")
    }

    /// How many workouts an answer to "held" lists.
    private static func count(_ held: String) -> Int {
        (try? JSONSerialization.jsonObject(with: Data(held.utf8)) as? [Any])?.count ?? 0
    }
}
