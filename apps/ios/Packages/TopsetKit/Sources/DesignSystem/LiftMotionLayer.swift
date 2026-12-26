import Foundation

/// One piece of a moving drawing, such as a thigh or the bar.
nonisolated struct LiftMotionLayer: Sendable {
    /// What it is filled with.
    nonisolated enum Ink: String, Decodable, Sendable {
        case body, kit, muscle
        /// An arm or a leg on the lifter's other side.
        case far
        /// Nothing: it clears what is behind it.
        case gap
    }

    /// The thin line cleared around it, which keeps it apart from what is behind it.
    nonisolated enum Cut: String, Decodable, Sendable {
        case always
        /// Only once the lift is under way: the drawing has no line there.
        case opens
    }

    /// As the file has it, in tenths of the drawing's own units.
    nonisolated struct Drawn: Decodable {
        let ink: Ink
        let cut: Cut?
        /// How many points each of its outlines has.
        let shapes: [Int]
        /// Across, down, across, down.
        let points: [Double]
        /// What it turns about, when it only moves and turns.
        let about: [Double]?
        /// Across, down and the turn in ten-thousandths of a radian, at each moment after the first.
        let moves: [[Double]]?
        /// How far each number in `points` has gone since the moment before.
        let bends: [[Double]]?
    }

    nonisolated enum Change: Sendable {
        case still
        case moves(about: SIMD2<Double>, [SIMD3<Double>])
        case bends([[SIMD2<Double>]])
    }

    let ink: Ink
    let cut: Cut?
    let shapes: [Int]
    let rest: [SIMD2<Double>]
    let change: Change

    /// How wide the cleared line is, as a part of the drawing's side.
    static let line = 0.0177

    /// - Parameters:
    ///   - corner: the drawing's top left corner, in the file's units.
    ///   - side: the drawing's side, in the file's units.
    init(_ drawn: Drawn, corner: SIMD2<Double>, side: Double) throws {
        func pairs(_ numbers: [Double]) -> [SIMD2<Double>] {
            stride(from: 0, to: numbers.count - 1, by: 2).map { SIMD2(numbers[$0], numbers[$0 + 1]) }
        }
        let count = drawn.shapes.reduce(0, +) * 2
        guard drawn.points.count == count, (drawn.bends ?? []).allSatisfy({ $0.count == count }),
            (drawn.moves ?? []).allSatisfy({ $0.count == 3 }), drawn.moves == nil || drawn.about?.count == 2
        else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: [], debugDescription: "Points don't match the outlines"))
        }
        ink = drawn.ink
        cut = drawn.cut
        shapes = drawn.shapes
        let start = pairs(drawn.points)
        rest = start.map { ($0 - corner) / side }
        if let moves = drawn.moves, let about = drawn.about {
            let turns = moves.map { SIMD3($0[0] / side, $0[1] / side, $0[2] / 10_000) }
            change = .moves(about: (SIMD2(about[0], about[1]) - corner) / side, [.zero] + turns)
        } else if let bends = drawn.bends {
            var last = start
            var poses = [rest]
            for bend in bends {
                last = zip(last, pairs(bend)).map { $0 + $1 }
                poses.append(last.map { ($0 - corner) / side })
            }
            change = .bends(poses)
        } else {
            change = .still
        }
    }

    /// Its points with the lift this far along, from 0 to 1.
    func points(at pose: Double) -> [SIMD2<Double>] {
        switch change {
        case .still: return rest
        case .moves: return rest.map { moved($0, at: pose) }
        case .bends(let poses):
            let span = Span(pose, of: poses.count)
            return rest.indices.map { point in span.between { poses[$0][point] } }
        }
    }

    /// Where a point that rides on this layer has gone. A layer that bends carries nothing.
    func moved(_ point: SIMD2<Double>, at pose: Double) -> SIMD2<Double> {
        guard case .moves(let about, let moves) = change else { return point }
        let move = Span(pose, of: moves.count).between { moves[$0] }
        let arm = point - about
        let (cosine, sine) = (cos(move.z), sin(move.z))
        let turned = SIMD2(arm.x * cosine - arm.y * sine, arm.x * sine + arm.y * cosine)
        return about + turned + SIMD2(move.x, move.y)
    }

    /// The cleared line's width with the lift this far along.
    func line(at pose: Double) -> Double {
        switch cut {
        case .always: Self.line
        case .opens: Self.line * min(1, pose * 5)
        case nil: 0
        }
    }
}

/// Where a pose falls among the moments a file has, and a smooth curve through them.
nonisolated private struct Span {
    private let index: Int
    private let part: Double
    private let count: Int

    init(_ pose: Double, of count: Int) {
        let place = min(max(pose, 0), 1) * Double(count - 1)
        index = max(0, min(count - 2, Int(place)))
        part = place - Double(index)
        self.count = count
    }

    func between<Value: SIMD>(_ value: (Int) -> Value) -> Value where Value.Scalar == Double {
        guard count > 1 else { return value(0) }
        let (from, to) = (value(index), value(index + 1))
        // Past either end the curve carries straight on.
        let before = index > 0 ? value(index - 1) : 2 * from - to
        let after = index + 2 < count ? value(index + 2) : 2 * to - from
        let straight = to - before
        let bow = 2 * before - 5 * from + 4 * to - after
        let twist = 3 * (from - to) + after - before
        return from + 0.5 * part * (straight + part * (bow + part * twist))
    }
}
