import Foundation

/// One moment a lifter can share as a card: a new best, a whole workout, a month or a
/// challenge's result,
/// with its words already written, so the card only lays them out. Every
/// number has a form without weights, for a lifter who keeps loads private.
public struct ShareMoment: Hashable, Sendable, Identifiable {
    public enum Kind: String, Hashable, Sendable {
        case best, workout, month, challenge
    }

    public var kind: Kind
    /// "New best", the workout's day ("Thursday"), or the month ("November").
    public var kicker: String
    /// The lift or workout name: "Back Squat", "Upper A".
    public var title: String
    /// The lift whose drawing the card shows.
    public var exerciseID: String?
    /// The one big number: "245 × 6 @ 8", "48 min".
    public var headline: String
    /// The big number with no load in it: "+5%", "48 min".
    public var headlineWithoutWeights: String
    /// One line under it: "Est. max 300 lb, up 15 lb".
    public var detail: String
    /// The same line with no load in it.
    public var detailWithoutWeights: String

    public var id: String { "\(kind.rawValue):\(title):\(headline)" }

    public init(
        kind: Kind, kicker: String, title: String, exerciseID: String?, headline: String,
        headlineWithoutWeights: String, detail: String, detailWithoutWeights: String
    ) {
        self.kind = kind
        self.kicker = kicker
        self.title = title
        self.exerciseID = exerciseID
        self.headline = headline
        self.headlineWithoutWeights = headlineWithoutWeights
        self.detail = detail
        self.detailWithoutWeights = detailWithoutWeights
    }
}
