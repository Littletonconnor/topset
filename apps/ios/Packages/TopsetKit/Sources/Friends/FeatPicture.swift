import DesignSystem
import Store
import SwiftUI
import Training

/// A challenge on one thing in one picture: someone doing it, with both numbers on
/// the scoreboard when it is between two, everyone on one bar, a deck of cards,
/// or the trail to the flag.
struct FeatPicture: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    let game: RaceGame
    let place: PicturePlace
    let light: TrailLight
    let faceSize: CGFloat

    var body: some View {
        switch kind {
        case .hang:
            BarHang(hangers: hangers.map(\.id), me: me, light: light, place: place) { face($0, $1) }
        case .deck: CardDeck(fan: DeckText.fan, light: light, place: place)
        case .firstMiles: trail
        default:
            ScoredMove(
                move, scores: scores, me: me, isOnTrack: kind == .mile, plate: plate, light: light, place: place
            ) {
                face($0, $1)
            }
        }
    }

    private var move: String {
        switch kind {
        case .mostReps: game.aim.exerciseID ?? RaceAim.lifts[0]
        case .mile: "outdoor-run"
        default: "push-up"
        }
    }

    /// The heaviest plate on the bar everyone lifts.
    private var plate: WeightPlate? {
        guard kind == .mostReps, let load = game.aim.loadLb ?? RaceAim.usual(kind).loadLb else { return nil }
        return NearestPlates.side(load).first.map { WeightPlate($0, metric: WeightUnit.current == .kilograms) }
    }

    /// Two people fit on the board; more are listed under it.
    static func hasBoard(_ kind: Race.Kind, sides: [Race.Side], game: RaceGame) -> Bool {
        game.hasScores && sides.count == 2 && (kind == .pushUps || kind == .mostReps || kind == .mile)
    }

    private var scores: [BoardScore] {
        guard Self.hasBoard(kind, sides: sides, game: game) else { return [] }
        let target = kind == .pushUps ? game.aim.target.map(Double.init) : nil
        return sides.map { side in
            BoardScore(
                id: side.id, text: FeatText.board(side, kind: kind),
                share: target.map { min(1, Double(side.best ?? 0) / max($0, 1)) }, isWinner: side.isFirst)
        }
    }

    /// The bar has room for a few: the lifter, and whoever hangs longest.
    private var hangers: [Race.Side] {
        sides.filter(\.me) + sides.filter { !$0.me }.sorted { $0.score(kind) > $1.score(kind) }
    }

    @ViewBuilder
    private var trail: some View {
        let far = game.aim.metres ?? RaceAim.usual(kind).metres ?? 0
        // Nobody walks past the flag.
        let walkers = sides.map { TrailWalker(id: $0.id, metres: min($0.metres, far)) }
        let way = TrailWay(finish: far, every: RaceAim.milestone())
        switch place {
        case .card, .underWords:
            TrailStrip(walkers: walkers, me: me, light: light, faceSize: faceSize, place: place, way: way) {
                face($0.id, faceSize)
            }
        case .screen(let covered, let words):
            TrailValley(walkers: walkers, me: me, light: light, covered: covered, words: words, way: way) {
                face($0.id, $1)
            }
        }
    }

    private var me: String? { sides.first(where: \.me)?.id }

    @ViewBuilder
    private func face(_ id: String, _ size: CGFloat) -> some View {
        if let side = sides.first(where: { $0.id == id }) { RaceFace(side: side, size: size) }
    }
}
