import DesignSystem
import SwiftUI

/// A challenge in one picture: two ends of a rope, everyone's bar on one rack,
/// their faces on the trail, a lane each on a track, or a game's own. Across a card, or the
/// whole screen behind its page.
struct RacePicture: View {
    let kind: Race.Kind
    let sides: [Race.Side]
    /// Where a game stands beside its people.
    var game = RaceGame()
    /// False holds everyone at the start, so a page can open and then move them to where they are.
    var ready = true
    var place = PicturePlace.card
    var light = TrailLight(at: .now)
    /// On a card's trail; the other pictures size their own.
    var faceSize: CGFloat = 32

    var body: some View {
        // The picture is laid out for where everyone ends up, so only they move.
        let now = sides.map { $0.arriving(ready) }
        switch kind {
        case .workouts:
            let ends = RaceRope(sides)
            TugOfWar(
                left: ends.mine.sides.map(\.id), right: ends.theirs.sides.map(\.id), pull: RaceRope(now).pull, me: me,
                light: light, place: place
            ) { face($0, $1) }
        case .lift:
            RaisedBars(
                bars: now.map { RaisedBar(id: $0.id, color: $0.color, gain: $0.gain) },
                highest: sides.map(\.gain).max() ?? 0, me: me, light: light, place: place,
                countsHoles: game.countsHoles
            ) { face($0, $1) }
        case .distance: trail(now)
        case .minutes:
            LaneTrack(
                runners: now.map { LaneRunner(id: $0.id, minutes: Double($0.minutes)) },
                most: Double(sides.map(\.minutes).max() ?? 0), me: me, light: light, place: place
            ) { face($0, $1) }
        case .ball, .bingo, .sun, .relay, .match:
            GamePicture(kind: kind, sides: now, game: game, place: place, light: light, faceSize: faceSize)
        case .pushUps, .mostReps, .deck, .hang, .mile, .firstMiles:
            FeatPicture(kind: kind, sides: now, game: game, place: place, light: light, faceSize: faceSize)
        }
    }

    @ViewBuilder
    private func trail(_ now: [Race.Side]) -> some View {
        let walkers = now.map { TrailWalker(id: $0.id, metres: $0.along) }
        switch place {
        case .card, .underWords:
            let way = TrailWay(every: RaceAim.milestone(), most: furthest)
            TrailStrip(walkers: walkers, me: me, light: light, faceSize: faceSize, place: place, way: way) {
                face($0.id, faceSize)
            }
        case .screen(let covered, let words):
            TrailValley(walkers: walkers, me: me, light: light, covered: covered, words: words, way: way) {
                face($0.id, $1)
            }
        }
    }

    /// Where each head start began, named when only one person had one.
    private var way: TrailWay {
        let ahead = sides.filter { RaceText.headStart($0) != nil }
        return TrailWay(
            marks: ahead.map(\.headStart), note: ahead.count == 1 ? ahead.first.map(RaceText.startedHere) : nil,
            mineFrom: sides.first(where: \.me)?.headStart ?? 0, every: RaceAim.milestone(), most: furthest)
    }

    /// Where whoever is ahead ends up, once everyone has set off.
    private var furthest: Double? { sides.map(\.along).max() }

    private var me: String? { sides.first(where: \.me)?.id }

    @ViewBuilder
    private func face(_ id: String, _ size: CGFloat) -> some View {
        // Whoever hasn't answered is there, but not in it yet.
        if let side = sides.first(where: { $0.id == id }) {
            RaceFace(side: side, size: size).opacity(side.isIn ? 1 : 0.45)
        }
    }
}

/// Someone in a challenge, ringed in their colour.
struct RaceFace: View {
    let side: Race.Side
    var size: CGFloat = 40

    var body: some View { FriendFace(id: side.id, name: side.name, me: side.me, size: size, color: side.color) }
}
