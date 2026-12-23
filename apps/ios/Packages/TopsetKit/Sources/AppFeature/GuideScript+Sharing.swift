import Foundation
import Training

/// Swapping a lift, and what friends and an AI bring.
extension GuideScript {
    /// Where the swap page stands.
    enum Swap: Equatable {
        case waiting
        case choosing(fromNowOn: Bool)
        case swapped(Start, fromNowOn: Bool)
    }

    /// How the lift swapped in starts.
    enum Start: Equatable {
        /// A weight worked out from the bench, in each hand.
        case eachHand(Double)
        /// A weight worked out from the bench.
        case weight
        /// Bodyweight: reps alone.
        case repsOnly
        /// Nothing to work a weight out from.
        case unknown
    }

    func swap(_ swap: Swap) -> Words {
        switch swap {
        case .waiting:
            return (
                String(localized: "Rack taken? Swap the lift"),
                String(
                    localized: "Tap ⋯ beside the name, then Swap. Everything you can do with a lift is in there.")
            )
        case .choosing(let fromNowOn):
            return fromNowOn
                ? (
                    String(localized: "This changes your plan"),
                    String(
                        localized: "Your program uses the new lift from today. Today only swaps it just this once.")
                )
                : (
                    String(localized: "Pick one that's free"),
                    String(localized: "These train the same muscles. Your sets and reps stay as planned.")
                )
        case .swapped(let start, let fromNowOn):
            let after =
                fromNowOn
                ? String(localized: "Undo it from Programs.") : String(localized: "Your bench is back next time.")
            return (
                fromNowOn ? String(localized: "Swapped from now on") : String(localized: "Swapped for today"),
                "\(Self.line(start)) \(after)"
            )
        }
    }

    private static func line(_ start: Start) -> String {
        switch start {
        case .eachHand(let load):
            String(localized: "It starts at \(loadLabel(load)) in each hand, based on your bench.")
        case .weight: String(localized: "The weight is worked out from your bench.")
        case .repsOnly: String(localized: "It's bodyweight, so you only log reps.")
        case .unknown: String(localized: "Type the weight you pick on your first set.")
        }
    }

    // MARK: Challenges

    /// Where the challenges page stands.
    enum Challenge: Equatable {
        case friend, group, race, done
    }

    func challenge(_ challenge: Challenge) -> Words {
        switch challenge {
        case .friend:
            (
                String(localized: "Challenge a friend"),
                String(localized: "Go head to head on a lift or a week. Tap A group to bring more people.")
            )
        case .group:
            (
                String(localized: "Or bring a whole group"),
                String(localized: "Race for points or share one target. Tap Workouts race to see one under way.")
            )
        case .race:
            (
                String(localized: "Fair for every level"),
                String(localized: "You score for doing your own plan. Close the steps to see everyone's place.")
            )
        case .done:
            (
                String(localized: "Invite friends when you're ready"),
                String(localized: "Send your link from You, under Friends. Your challenges then show up on Today.")
            )
        }
    }

    // MARK: An AI's draft

    /// Where the draft page stands.
    enum Draft: Equatable {
        case open, accepted
        /// The sheet was closed without an answer.
        case putAway
    }

    func draft(_ draft: Draft, author: String) -> Words {
        switch draft {
        case .open:
            (
                String(localized: "\(author.prefix(1).uppercased() + author.dropFirst()) drafts, you decide"),
                String(
                    localized: "It can read your training and write you a program. Nothing starts until you tap Accept."
                )
            )
        case .accepted:
            (
                String(localized: "It starts Monday"),
                String(
                    localized:
                        "Your current program runs until then. Undo it any time in Programs, under Change log.")
            )
        case .putAway:
            (
                String(localized: "It waits for you"),
                String(localized: "A draft stays on Today until you answer it. Your plan is the same until then.")
            )
        }
    }

    var today: Words {
        (
            String(localized: "You're ready to train"),
            String(
                localized: "Programs has your plan, History has every lift, and You has your settings and this guide.")
        )
    }
}
