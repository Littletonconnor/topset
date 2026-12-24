import Foundation
import Training

/// One moment a lifter can share as a card: a new best, a whole workout, a month, a year or a
/// challenge's result, with its words already written, so the card only lays them out. Every
/// number has a form without weights, for a lifter who keeps loads private.
public struct ShareMoment: Hashable, Sendable, Identifiable {
    public enum Kind: String, Hashable, Sendable {
        case best, workout, month, year, challenge
    }

    /// One lift on a workout's, month's or year's card.
    public struct Line: Hashable, Sendable {
        /// "Back Squat".
        public var name: String
        /// Its top set, "245 × 6 @ 8", or how far it moved, "+5%".
        public var figure: String
        /// The same with no load in it: "4 sets".
        public var figureWithoutWeights: String
        /// A new best in the workout, marked with the gold star.
        public var isBest: Bool

        public init(name: String, figure: String, figureWithoutWeights: String, isBest: Bool = false) {
            self.name = name
            self.figure = figure
            self.figureWithoutWeights = figureWithoutWeights
            self.isBest = isBest
        }
    }

    /// Days trained in one week or month, for a recap's bars.
    public struct Bar: Hashable, Sendable {
        /// "Nov 2", or "N" for a year's November.
        public var label: String
        public var value: Int

        public init(label: String, value: Int) {
            self.label = label
            self.value = value
        }
    }

    public var kind: Kind
    /// "New best", the workout's day ("Thursday, December 18"), the month ("November") or the year ("2026").
    public var kicker: String
    /// The lift or workout name: "Back Squat", "Upper A", or a recap's "12 days".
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
    /// Every lift, for a workout; the lifts that moved, for a month or year.
    public var lines: [Line]
    /// The days trained each week or month, for a month or year.
    public var bars: [Bar]

    public var id: String { "\(kind.rawValue):\(kicker):\(title):\(headline)" }

    /// Whether the card says a weight that Show weights could hide. A race's and a recap's say none.
    public var hasWeights: Bool {
        switch kind {
        case .best, .workout: true
        case .month, .year, .challenge: false
        }
    }

    /// A card that lists its lifts, rather than one big number beside a drawing.
    public var isList: Bool {
        switch kind {
        case .workout, .month, .year: true
        case .best, .challenge: false
        }
    }

    /// The moment as plain text, one lift a line, for a message or a notes app.
    /// - Parameter unit: named once over the sets, as sets are written without it.
    public func text(weights: Bool, unit: WeightUnit = .current) -> String {
        let top = [
            kind == .workout ? title : "\(kicker): \(title)", kind == .workout ? kicker : nil,
            weights ? detail : detailWithoutWeights,
        ]
        var rows = lines.map { line in
            let figure = "\(line.name): \(weights ? line.figure : line.figureWithoutWeights)"
            return line.isBest ? "\(figure), new best" : figure
        }
        if kind == .workout, weights, !rows.isEmpty { rows.insert("Top sets, weights in \(unit.symbol)", at: 0) }
        return ([top.compactMap { $0 }.joined(separator: "\n")] + (rows.isEmpty ? [] : [rows.joined(separator: "\n")]))
            .joined(separator: "\n\n")
    }

    public init(
        kind: Kind, kicker: String, title: String, exerciseID: String?, headline: String,
        headlineWithoutWeights: String, detail: String, detailWithoutWeights: String, lines: [Line] = [],
        bars: [Bar] = []
    ) {
        self.kind = kind
        self.kicker = kicker
        self.title = title
        self.exerciseID = exerciseID
        self.headline = headline
        self.headlineWithoutWeights = headlineWithoutWeights
        self.detail = detail
        self.detailWithoutWeights = detailWithoutWeights
        self.lines = lines
        self.bars = bars
    }
}
