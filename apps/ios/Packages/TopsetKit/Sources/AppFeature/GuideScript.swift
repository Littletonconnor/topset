import Foundation
import Training

/// What the guide's card says in each state of each page. Every number is the
/// practice's own, worked out by the same rules as a real workout, so the
/// words always match the screen under them.
struct GuideScript {
    typealias Words = (title: String, text: String)

    /// A lifter in their first year reads the reps they had left, never RPE.
    let countsRepsLeft: Bool

    /// - Parameters:
    ///   - isOpen: How to do it is on screen.
    ///   - wasRead: it was, and was closed.
    func form(isOpen: Bool, wasRead: Bool) -> Words {
        if isOpen {
            return (
                String(localized: "Watch it, then read the cues"),
                String(localized: "They follow the rep from setup to the top. Tap the picture to see it again.")
            )
        }
        return wasRead
            ? (
                String(localized: "Every lift has one"),
                String(localized: "Open it before your first set of anything new. Next, log a set.")
            )
            : (
                String(localized: "See how a lift is done"),
                String(localized: "Tap ⋯ beside the name, then How to do it.")
            )
    }

    func log(isLogged: Bool) -> Words {
        isLogged
            ? (
                String(localized: "That's a set logged"),
                String(
                    localized: "Your rest is running and set 2 is ready. In a workout, both show on your Lock Screen.")
            )
            : (
                String(localized: "Log a set"),
                String(
                    localized: "Load each side to match the picture, lift, then tap ✓. Tap a number to change it.")
            )
    }

    // MARK: Rating

    /// Where the rating page stands.
    enum Rating: Equatable {
        case waiting
        case keypad
        /// Rated, with the load just lifted and the next set's now.
        case rated(rpe: Double, fromLb: Double, toLb: Double)
    }

    func rate(_ rating: Rating) -> Words {
        switch rating {
        case .waiting:
            let button = countsRepsLeft ? String(localized: "Add reps left") : String(localized: "Add RPE")
            return (
                String(localized: "Say how hard it was"),
                String(localized: "Tap \(button). It tells Topset whether your next sets should be lighter or heavier.")
            )
        case .keypad:
            return countsRepsLeft
                ? (
                    String(localized: "How many more could you do?"),
                    String(localized: "Pick the good reps you had left. Your plan asks for 2.")
                )
                : (
                    String(localized: "How many reps were left?"),
                    String(localized: "RPE 8 means you had 2 more good reps in you. That's what your plan asks for.")
                )
        case .rated(let rpe, let from, let to):
            return rated(rpe, from: from, to: to)
        }
    }

    private func rated(_ rpe: Double, from: Double, to: Double) -> Words {
        let was = loadLabel(from)
        let now = loadLabel(to)
        if to > from {
            return (
                String(localized: "Too light, so it went up"),
                String(localized: "You had \(Self.left(rpe)), so your next sets are \(now). Undo goes back to \(was).")
            )
        }
        if to < from {
            return (
                String(localized: "Too heavy, so it came down"),
                String(localized: "You had \(Self.left(rpe)), so your next sets are \(now). Undo goes back to \(was).")
            )
        }
        switch rpe {
        case 8:
            return (
                String(localized: "Right on plan"),
                String(localized: "That's the effort your plan asks for, so your next sets stay at \(was).")
            )
        case 7:
            let picked = decimalText(10 - rpe)
            let text =
                countsRepsLeft
                ? String(localized: "\(picked) left is near the 2 left in your plan, so your next sets stay at \(was).")
                : String(
                    localized:
                        "RPE \(decimalText(rpe)) is near the RPE 8 in your plan, so your next sets stay at \(was)."
                )
            return (String(localized: "Close to plan"), text)
        default:
            // The new weight was undone.
            return (
                String(localized: "Back to your plan"),
                String(localized: "Your next sets are \(was) again. You always have the last word.")
            )
        }
    }

    /// "4 or more left", "nothing left", "1 left".
    private static func left(_ rpe: Double) -> String {
        switch rpe {
        case ...6: String(localized: "4 or more left")
        case 10...: String(localized: "nothing left")
        default: String(localized: "\(decimalText(10 - rpe)) left")
        }
    }

    // MARK: The next weight

    /// - Parameter change: how much the bench goes up; nil when it stayed.
    func weight(change: Double?, sawReason: Bool) -> Words {
        if sawReason {
            return (
                String(localized: "Every weight has a reason"),
                String(localized: "Hit the top of the range on every set and it goes up. Until then, it stays.")
            )
        }
        let title = String(localized: "Finish, and see what's next")
        guard let change, change > 0 else {
            return (title, String(localized: "Every lift shows its weight for next time. Tap your bench to see why."))
        }
        let step = loadLabel(change)
        return (
            title,
            String(localized: "All 3 sets hit 10 reps, so your bench goes up \(step) next time. Tap it to see why.")
        )
    }
}
