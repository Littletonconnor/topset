import Contracts
import Foundation
import Store
import Training

/// The lines Ran with writes on Friends and a friend's page, kept
/// apart from the views so each wording is tested.
enum RanWithText {
    /// "Ana ran with you?"
    static func ask(_ ask: RanWithAskRecord) -> String {
        "\(FriendsText.firstName(ask.fromName)) ran with you?"
    }

    /// "5 km · 28:40 · Yesterday", the friend's run.
    static func run(_ ask: RanWithAskRecord, unit: WeightUnit = .current, now: Date = .now) -> String {
        [
            ChallengeText.distance(ask.metres, unit: unit),
            ask.seconds.map { timeText($0) },
            FriendsText.day(ask.localDate, now: now),
        ].compactMap { $0 }.joined(separator: " · ")
    }

    /// What a yes does: links the lifter's run, or adds one.
    static func yesDetail(_ ask: RanWithAskRecord) -> String {
        ask.match == nil ? "Yes adds this run to your log." : "Yes links it to your run."
    }

    /// "2 runs together this month · 8.1 mi"; nil before any.
    static func together(_ count: RunsTogetherCount?, unit: WeightUnit = .current) -> String? {
        guard let count else { return nil }
        let runs = count.runs == 1 ? "1 run together this month" : "\(count.runs) runs together this month"
        return "\(runs) · \(ChallengeText.distance(count.metres, unit: unit))"
    }

    /// Why an answer didn't go through; nil when it did.
    static func problem(_ answer: SyncService.StepAnswer) -> String? {
        switch answer {
        case .done: nil
        case .refused(let why): why
        case .needsAccount: String(localized: "Sign in to run together.")
        case .offline: String(localized: "Connect to the internet and try again.")
        }
    }
}
