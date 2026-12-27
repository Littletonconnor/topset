import Foundation

/// One go at a challenge counted on trust: push-ups added, a hang or a deck
/// timed, or one of those taken back. When it was done tells goes apart, so
/// one sent twice counts once.
public struct ChallengeGo: Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable { case add, hang, deck, undo }

    public var kind: Kind
    /// Push-ups, or seconds; 0 for one taken back.
    public var amount: Int
    /// To the second, as it is sent.
    public var at: Date

    public init(_ kind: Kind, amount: Int = 0, at date: Date = .now) {
        self.kind = kind
        self.amount = amount
        at = Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded(.down))
    }

    /// Takes this one back.
    public var undone: ChallengeGo { ChallengeGo(.undo, at: at) }

    /// The outbox's record id: "<challenge id>:add:20:1798396000".
    public func key(for challengeID: String) -> String {
        "\(challengeID):\(kind.rawValue):\(amount):\(Int(at.timeIntervalSince1970))"
    }

    /// Reads that id back; nil for anything else.
    public static func read(_ key: String) -> (challengeID: String, go: ChallengeGo)? {
        let parts = key.split(separator: ":").map(String.init)
        guard parts.count == 4, let kind = Kind(rawValue: parts[1]), let amount = Int(parts[2]),
            let seconds = Int(parts[3])
        else { return nil }
        return (parts[0], ChallengeGo(kind, amount: amount, at: Date(timeIntervalSince1970: Double(seconds))))
    }
}
