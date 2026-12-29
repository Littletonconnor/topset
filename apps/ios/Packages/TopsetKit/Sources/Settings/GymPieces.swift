import DesignSystem
import Foundation

/// The pieces of a gym worth picturing, from the equipment it has: a few that say what kind of gym it is.
enum GymPieces {
    static func of(_ kit: Set<String>) -> [GymFloor.Piece] {
        let has = { (any: Set<String>) in !kit.isDisjoint(with: any) }
        let hasBench = has(["bench", "incline_bench"])
        let hasRack = has(["squat_rack"]) && has(["barbell"])
        var pieces: [GymFloor.Piece] = []
        if has(["cable", "lat_pulldown", "seated_row_station", "machine"]) { pieces.append(.cable) }
        // Four wouldn't fit beside a rack, and a gym with one has more to show.
        if has(["kettlebell"]), !hasRack { pieces.append(.kettlebells) }
        if hasRack { pieces.append(.rack(hasBench: hasBench)) } else if hasBench { pieces.append(.bench) }
        if has(["dumbbell"]) { pieces.append(.dumbbells) }
        return pieces.isEmpty ? [.mat] : pieces
    }

    /// What a piece is called; nil for the mat, which stands for having none of them.
    static func name(_ piece: GymFloor.Piece) -> String? {
        switch piece {
        case .cable: String(localized: "machines")
        case .rack: String(localized: "squat rack")
        case .bench: String(localized: "bench")
        case .dumbbells: String(localized: "dumbbells")
        case .kettlebells: String(localized: "kettlebells")
        case .mat: nil
        }
    }
}
