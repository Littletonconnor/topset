import Contracts
import Foundation

/// What a lift two friends both train says about them: gains when both have
/// 12 weeks of it, else levels. Never a weight.
enum SharedLiftText {
    /// "You +4%, Riley +3% in 12 weeks", or "You Intermediate, Riley Advanced".
    static func line(_ lift: SharedLiftRecord, friend: String) -> String {
        if let mine = lift.myGainPct, let theirs = lift.theirGainPct {
            return String(localized: "You \(RaceText.gain(mine)), \(friend) \(RaceText.gain(theirs)) in 12 weeks")
        }
        guard lift.mine != nil || lift.theirs != nil else { return String(localized: "You both train it") }
        return String(
            localized: "You: \(FriendsText.level(lift.mine)) · \(friend): \(FriendsText.level(lift.theirs))")
    }
}
