import Contracts
import DesignSystem
import SwiftUI

/// A game in one picture: whoever has the ball, the lifter's bingo card, the
/// sun, the baton on its way to the flag, or the set that was called. Before it starts, how it could go.
struct GamePicture: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    let game: RaceGame
    let place: PicturePlace
    let light: TrailLight
    let faceSize: CGFloat

    var body: some View {
        switch kind {
        case .ball: ball
        case .bingo:
            let play = sides.first(where: \.me)?.play
            BingoCard(
                squares: game.card.isEmpty ? [0, 4, 5] : play?.squares ?? [], line: play?.line ?? [], light: light,
                place: place)
        case .sun: sun
        case .relay: relay
        default:
            let move = game.match?.move ?? .pushUp
            ScoredMove(
                move.rawValue, notches: sides.first(where: \.me)?.play.target.map { move.isHeld ? $0 / 5 : $0 } ?? 0,
                light: light, place: place)
        }
    }

    private var me: String? { sides.first(where: \.me)?.id }

    @ViewBuilder
    private var ball: some View {
        let ids = sides.map(\.id)
        if let holder = game.holderID ?? ids.first {
            HeldBall(
                holder: holder, others: ids,
                // Nobody has it before the start, so it is on its way.
                catcher: game.holderID == nil ? ids.dropFirst().first : game.throwingTo, me: me, light: light,
                place: place
            ) { face($0, $1) }
        }
    }

    @ViewBuilder
    private var sun: some View {
        // Each person's marks stay together, the lifter's own first.
        let done = sides.flatMap { Array(repeating: $0.color, count: $0.done) }
        let planned = max(done.count, sides.reduce(0) { $0 + $1.planned })
        switch (game.keptUp, game.sun) {
        case (let ended?, _):
            KeptSun(
                height: 0.6, isDown: ended == .lost, done: done, planned: planned, light: light, place: place)
        case (nil, let now?):
            KeptSun(
                height: now.height, byMorning: now.byMorning, isDown: now.setOn != nil, done: done, planned: planned,
                light: light, place: place)
        case (nil, nil): KeptSun(height: 0.55, byMorning: 0.35, light: light, place: place)
        }
    }

    @ViewBuilder
    private var relay: some View {
        let course = RelayCourse(sides, order: game.order)
        switch place {
        case .card, .underWords:
            TrailStrip(walkers: course.walkers, me: me, light: light, faceSize: faceSize, place: place, way: course.way)
            {
                face($0.id, faceSize)
            }
        case .screen(let covered, let words):
            TrailValley(
                walkers: course.walkers, me: me, light: light, covered: covered, words: words, way: course.way
            ) { face($0.id, $1) }
        }
    }

    @ViewBuilder
    private func face(_ id: String, _ size: CGFloat) -> some View {
        if let side = sides.first(where: { $0.id == id }) { RaceFace(side: side, size: size) }
    }
}

/// A relay laid along one trail: each leg after the last, everyone standing
/// where theirs begins until they have the baton, and the flag at the end.
struct RelayCourse: Equatable {
    let walkers: [TrailWalker]
    let way: TrailWay

    /// - Parameter order: the runners as they carry the baton; before it starts, the lifter first.
    init(_ sides: [Race.Side], order: [String]) {
        let isOn = sides.contains { $0.play.leg != nil }
        let runners = isOn && !order.isEmpty ? order.compactMap { id in sides.first { $0.id == id } } : sides
        var walkers: [TrailWalker] = []
        var ends: [Double] = []
        var (start, reached, mineFrom) = (0.0, 0.0, 0.0)
        for (index, runner) in runners.enumerated() {
            let leg = runner.play.leg ?? 5000
            // Before it starts, the first of them is on the way.
            let done = isOn ? min(runner.metres, leg) : index == 0 ? leg * 0.6 : 0
            walkers.append(TrailWalker(id: runner.id, metres: start + done))
            if done > 0 { reached = start + done }
            if runner.me { mineFrom = start }
            start += leg
            ends.append(start)
        }
        self.walkers = walkers
        way = TrailWay(
            marks: Array(ends.dropLast()), finish: start, reached: reached, mineFrom: mineFrom,
            hasBaton: !isOn || runners.contains(where: \.play.hasBaton))
    }
}
