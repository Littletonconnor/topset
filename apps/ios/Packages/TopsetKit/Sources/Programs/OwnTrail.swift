import DesignSystem
import Store
import SwiftUI
import Training

/// The lifter alone on a trail to a flag, as far along as their minutes this
/// week: short of it until the target is met, and past it from then on.
struct OwnTrail: Equatable {
    let minutes: Int
    let target: Int

    private static let me = "me"
    /// The furthest a week still short of its target goes, so the pin stands before the flag and never over it.
    private static let before = 0.94
    /// The least a week that made it goes, so the flag is in plain sight behind the pin.
    private static let past = 1.2

    private var isThere: Bool { CardioTarget.toGo(minutes, of: target) == 0 }

    /// The hour's light, and dusk over a week that made it.
    func light(at date: Date) -> TrailLight { isThere ? .dusk : TrailLight(at: date) }

    /// How far along the pin stands, in minutes.
    var along: Double {
        let (walked, flag) = (Double(minutes), Double(target))
        return isThere ? max(walked, flag * Self.past) : min(walked, flag * Self.before)
    }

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
