import SwiftUI

/// The numbers a card shows on its way from one to another: a flip board
/// falls through a few in between, as a real one does.
enum FlipSteps {
    /// The most times a card turns.
    private static let most = 3

    /// - Returns: at least one, the last always `new`.
    static func between(_ old: String, _ new: String) -> [String] {
        guard old != new else { return [new] }
        if let from = Int(old), let to = Int(new) {
            return steps(from, to).map(String.init).dropLast() + [new]
        }
        if let from = seconds(old), let to = seconds(new) {
            return steps(from, to).map(time).dropLast() + [new]
        }
        return [old, new]
    }

    private static func steps(_ from: Int, _ to: Int) -> [Int] {
        let turns = min(most, abs(to - from))
        return (0...turns).map { from + Int((Double(to - from) * Double($0) / Double(turns)).rounded()) }
    }

    /// "7:42" as 462.
    private static func seconds(_ text: String) -> Int? {
        let parts = text.split(separator: ":").map { Int($0) }
        guard parts.count == 2, let minutes = parts[0], let seconds = parts[1] else { return nil }
        return minutes * 60 + seconds
    }

    private static func time(_ seconds: Int) -> String {
        let rest = seconds % 60
        return "\(seconds / 60):\(rest < 10 ? "0" : "")\(rest)"
    }
}

/// Someone's card on the board. A new number falls into place flap by flap,
/// and with something to get to, ten marks under it fill as they get there.
struct FlipCard: View {
    let score: BoardScore
    let mine: Bool
    let board: ScoreboardShape
    let light: TrailLight

    @State private var before: BoardScore?
    /// How many new numbers there have been, and how many have played.
    @State private var changes = 0
    @State private var played = 0.0

    /// Over the card for its rings, and under it for the pack and the marks, in the board's units.
    static let over: CGFloat = 16
    static let under: CGFloat = 22

    var body: some View {
        FlipDrawing(
            from: before ?? score, to: score, mine: mine, board: board, light: light,
            progress: played - Double(changes) + 1
        )
        .onChange(of: score) { old, _ in
            before = old
            changes += 1
            Motion.animate(.weight) { played = Double(changes) }
        }
    }
}

private struct FlipDrawing: View, Animatable {
    let from: BoardScore
    let to: BoardScore
    let mine: Bool
    let board: ScoreboardShape
    let light: TrailLight
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let done = min(1, max(0, progress))
        Canvas { context, _ in
            var card = context
            card.translateBy(x: 0, y: FlipCard.over * board.unit)
            let painter = FlipPainter(size: board.card(0).size, unit: board.unit, light: light)
            painter.card(faces, progress: done, in: card)
            if board.hasMarks {
                let share = (from.share ?? 0) + ((to.share ?? 0) - (from.share ?? 0)) * done
                painter.marks(share, mine: mine, in: card)
            }
        }
    }

    /// The colour turns with the last flap.
    private var faces: [CardFace] {
        let steps = FlipSteps.between(from.text, to.text)
        return steps.enumerated().map { step, text in
            CardFace(text: text, inks: inks(step == steps.count - 1 ? to : from))
        }
    }

    private func inks(_ score: BoardScore) -> CardInks { score.isWinner ? .gold : mine ? .mine : .plain }
}

/// A card's colours: the top half from its top to the fold, then the bottom half.
struct CardInks: Equatable {
    let top: [Color]
    let bottom: [Color]
    let ink: Color

    private static let dark = TrailLight.color(0x12303C)
    /// The lifter's own.
    static let mine = CardInks(
        top: [TrailLight.color(0x1F7FF2), TrailLight.color(0x0E72EA)],
        bottom: [TrailLight.color(0x0A6AE0), TrailLight.color(0x085CC9)], ink: .white)
    static let plain = CardInks(
        top: [.white, TrailLight.color(0xFBFAF5)], bottom: [TrailLight.color(0xECE8DC), TrailLight.color(0xF6F2E8)],
        ink: dark)
    /// For whoever got there first.
    static let gold = CardInks(
        top: [TrailLight.color(0xFFD860), TrailLight.color(0xF7C22F)],
        bottom: [TrailLight.color(0xEFB112), TrailLight.color(0xF4BE28)], ink: dark)
}
