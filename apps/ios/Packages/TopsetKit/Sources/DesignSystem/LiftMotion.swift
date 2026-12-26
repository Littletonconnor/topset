import CoreGraphics
import Foundation
import os

/// One rep of a lift, worked out ahead of time from its drawing: the drawing's
/// own outlines, bent at the joints, at a few moments from the drawing's pose
/// to the other end of the lift. The phone fills in the moments between.
/// Lengths are parts of the drawing's side, from its top left corner.
nonisolated struct LiftMotion: Sendable {
    /// One part of the rep: a move, or a hold.
    nonisolated struct Beat: Decodable, Sendable {
        /// The names a guide may give what the lifter does from some way through the beat, 0 to 1.
        nonisolated struct Cues: Decodable, Sendable {
            let from: Double
            let names: [String]
        }

        let seconds: Double
        /// Where it ends: 0 is the drawing's pose, 1 the other end of the lift.
        let to: Double
        let cues: [Cues]
    }

    let beats: [Beat]
    /// Back to front.
    let layers: [LiftMotionLayer]
    /// Everywhere the lifter and the weight go.
    let reach: CGRect
    /// The layer each of the drawing's plates moves with, in the order of `DrawingPlate.held`.
    let hubs: [Int]
    /// Exercises that share the drawing and don't do this movement, such as a hold.
    let stays: Set<String>

    /// How long one rep takes.
    var seconds: Double { beats.reduce(0) { $0 + $1.seconds } }

    /// The room the whole rep needs. `feet` is where the drawing's feet are.
    func room(feet: CGFloat) -> LiftRoom {
        LiftRoom(rise: feet - reach.minY, sink: max(0, reach.maxY - feet), left: reach.minX, right: reach.maxX)
    }

    /// Where the lifter is, this many seconds into a set of reps. Nil once they are done.
    func moment(at time: Double, reps: Int) -> LiftMoment? {
        guard time < seconds * Double(reps) else { return nil }
        var left = max(0, time).truncatingRemainder(dividingBy: seconds)
        var from = 0.0
        for (index, beat) in beats.enumerated() {
            if left < beat.seconds {
                let through = left / beat.seconds
                return LiftMoment(beat: index, through: through, pose: from + (beat.to - from) * Self.eased(through))
            }
            left -= beat.seconds
            from = beat.to
        }
        return nil
    }

    /// The guide's cue the lifter is on at a moment, out of the ones the guide has.
    func cue(at moment: LiftMoment, in names: [String]) -> String? {
        beats[moment.beat].cues.last { $0.from <= moment.through }?.names.first { names.contains($0) }
    }

    /// The guide coaches the movement, so its cues can light up with it.
    func suits(_ names: [String]) -> Bool {
        beats.contains { beat in beat.cues.contains { $0.names.contains { names.contains($0) } } }
    }

    /// Starts and stops as a weight does, with no jolt at either end.
    static func eased(_ through: Double) -> Double {
        through * through * through * (through * (through * 6 - 15) + 10)
    }
}

/// A moment in a rep.
nonisolated struct LiftMoment: Equatable, Sendable {
    /// Which part of the rep it is in.
    let beat: Int
    /// How far through that part, from 0 to 1.
    let through: Double
    /// Where between the drawing's pose, 0, and the other end of the lift, 1.
    let pose: Double
}

extension LiftMotion: Decodable {
    private enum CodingKeys: String, CodingKey { case square, reach, beats, hubs, stays, layers }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let square = try values.decode([Double].self, forKey: .square)
        let reach = try values.decode([Double].self, forKey: .reach)
        beats = try values.decode([Beat].self, forKey: .beats)
        hubs = try values.decode([Int].self, forKey: .hubs)
        stays = try values.decodeIfPresent(Set<String>.self, forKey: .stays) ?? []
        let drawn = try values.decode([LiftMotionLayer.Drawn].self, forKey: .layers)
        guard square.count == 3, square[2] > 0, reach.count == 4, beats.allSatisfy({ $0.seconds > 0 }),
            hubs.allSatisfy(drawn.indices.contains)
        else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Not a lift"))
        }
        let side = square[2]
        self.reach = CGRect(
            x: (reach[0] - square[0]) / side, y: (reach[1] - square[1]) / side, width: reach[2] / side,
            height: reach[3] / side)
        layers = try drawn.map { try LiftMotionLayer($0, corner: SIMD2(square[0], square[1]), side: side) }
    }
}

extension LiftMotion {
    private static let folder = "LiftMotions"
    private static let log = Logger(subsystem: "app.topset.Topset", category: "design-system")

    /// The drawings that move.
    static let drawings = Set(
        (Bundle.module.urls(forResourcesWithExtension: "json", subdirectory: folder) ?? [])
            .map { $0.deletingPathExtension().lastPathComponent })

    /// How a catalog lift moves. Nil when its drawing stays still, and for a
    /// lift that shares the drawing and is done another way.
    @MainActor
    static func of(_ exerciseID: String) -> LiftMotion? {
        guard let guide = LiftGuide.of(exerciseID) else { return nil }
        let drawing = ExerciseIconMap.drawing(for: exerciseID)
        guard drawings.contains(drawing) else { return nil }
        let motion = kept[drawing] ?? read(drawing)
        kept[drawing] = motion
        return motion.flatMap { !$0.stays.contains(exerciseID) && $0.suits(guide.cues.map(\.phase)) ? $0 : nil }
    }

    /// The ones read so far, so a screen that draws again never waits for the file.
    @MainActor private static var kept: [String: LiftMotion] = [:]

    /// Nil, with a fault in the log, when the file can't be read: the drawing then stays still.
    static func read(_ drawing: String) -> LiftMotion? {
        guard let url = Bundle.module.url(forResource: drawing, withExtension: "json", subdirectory: folder) else {
            log.fault("A lift's motion is missing from the DesignSystem bundle")
            return nil
        }
        do {
            return try JSONDecoder().decode(LiftMotion.self, from: Data(contentsOf: url))
        } catch {
            log.fault("A lift's motion did not decode: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
