import DesignSystem
import Store
import SwiftUI
import Training

/// The lifter alone on a trail to a flag, as far along as their minutes this week.
struct OwnTrail: Equatable {
    let minutes: Int
    let target: Int

    private static let me = "me"
    /// Where the pin stops, so it stands beside the flag and never over it.
    private static let beside = 0.94

    private var isThere: Bool { CardioTarget.toGo(minutes, of: target) == 0 }

    /// The hour's light, and dusk over a week that made it.
    func light(at date: Date) -> TrailLight { isThere ? .dusk : TrailLight(at: date) }

    /// How far along the pin stands, in minutes.
    var along: Double { min(Double(minutes), Double(target) * Self.beside) }

    func strip(at date: Date) -> some View {
        TrailStrip(
            walkers: [TrailWalker(id: Self.me, metres: along)], me: Self.me, light: light(at: date), faceSize: 40,
            way: TrailWay(finish: Double(target))
        ) { _ in
            FriendFace(id: Self.me, name: "", me: true, size: 40)
        }
    }

    func valley(at date: Date, covered: CGFloat) -> some View {
        TrailValley(
            walkers: [TrailWalker(id: Self.me, metres: along)], me: Self.me, light: light(at: date),
            covered: covered, way: TrailWay(finish: Double(target))
        ) { _, size in
            FriendFace(id: Self.me, name: "", me: true, size: size)
        }
    }
}
