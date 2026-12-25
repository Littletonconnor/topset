import DesignSystem
import Foundation

/// How far a friend on the trail is from the lifter, now and before the run
/// or walk that just ended.
struct TrailGap: Identifiable, Equatable {
    let id: String
    /// Metres the friend is ahead of the lifter; below zero, behind.
    let now: Double
    let before: Double

    /// Whoever is next ahead and next behind, once the lifter has gone `metres` further.
    static func around(_ me: String?, in week: FriendsWeek, before metres: Double) -> [TrailGap] {
        guard let mine = week.walkers.first(where: { $0.id == me })?.metres else { return [] }
        let others = week.walkers.filter { $0.id != me && $0.metres > 0 }.sorted { $0.metres < $1.metres }
        let near = [others.first { $0.metres > mine }, others.last { $0.metres <= mine }].compactMap { $0 }
        return near.map {
            TrailGap(
                id: $0.id, now: FriendsText.gap($0.metres, past: mine),
                before: FriendsText.gap($0.metres, past: mine - metres))
        }
    }

    /// "0.7 mi behind Maya", "3.4 mi ahead of Jo" or "Level with Jo".
    func line(_ name: String) -> String {
        if now == 0 { return String(localized: "Level with \(name)") }
        return now > 0
            ? String(localized: "\(FriendsText.distance(now)) behind \(name)")
            : String(localized: "\(FriendsText.distance(-now)) ahead of \(name)")
    }

    /// "It was 2.8 mi before this", or that the lifter just went past; nil when they were ahead already.
    var wasLine: String? {
        if now > 0 { return String(localized: "It was \(FriendsText.distance(before)) before this") }
        return now < 0 && before > 0 ? String(localized: "You just went past") : nil
    }
}
