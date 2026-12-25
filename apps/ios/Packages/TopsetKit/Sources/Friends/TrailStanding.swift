import DesignSystem
import Foundation

/// Where the lifter is on the week's trail, in words: their distance, their
/// place, the gaps to whoever is next ahead and next behind, and whether
/// someone has gone past since they last looked.
struct TrailStanding: Equatable {
    /// Someone who was behind the lifter and is now ahead.
    struct Pass: Equatable {
        let id: String
        let name: String
        /// How far ahead they are: "1.9 mi".
        let ahead: String
    }

    /// "6.4", in the lifter's long unit, and "mi".
    let distance: String
    /// "2nd of 4", "First out this week", or nil before the lifter goes out.
    let place: String?
    /// "2.8 mi behind Maya, 1.3 mi ahead of Jo", or what to do first.
    let gaps: String
    let passed: Pass?
    /// Everyone behind the lifter now, kept to tell a pass next time.
    let behind: Set<String>

    /// - Parameters:
    ///   - me: the lifter's athlete id.
    ///   - seen: who was behind the lifter when they last looked, this week.
    init(_ week: FriendsWeek, me: String?, names: [String: String], seen: Set<String> = []) {
        let mine = week.walkers.first { $0.id == me }?.metres ?? 0
        distance = FriendsText.distance(mine)
        let others = week.walkers.filter { $0.id != me && $0.metres > 0 }.sorted { $0.metres < $1.metres }
        // Level to the metre is level: nobody is a hair ahead.
        let ahead = others.filter { $0.metres > mine }
        let trailing = others.filter { $0.metres <= mine }
        behind = Set(trailing.map(\.id))
        let name = { (id: String) in FriendsText.firstName(names[id] ?? "") }
        passed = ahead.last { seen.contains($0.id) }.map {
            Pass(id: $0.id, name: name($0.id), ahead: FriendsText.distance(FriendsText.gap($0.metres, past: mine)))
        }
        guard mine > 0 else {
            place = nil
            gaps =
                ahead.first.map {
                    String(localized: "\(name($0.id)) is \(FriendsText.distance($0.metres)) up the trail.")
                }
                ?? String(localized: "A walk or a run moves you along.")
            return
        }
        guard !others.isEmpty else {
            place = String(localized: "First out this week")
            gaps = String(localized: "Friends join you here when they walk or run.")
            return
        }
        place = String(localized: "\(Self.ordinal(ahead.count + 1)) of \(others.count + 1)")
        gaps = [
            ahead.first.map {
                let gap = FriendsText.gap($0.metres, past: mine)
                return gap == 0
                    ? String(localized: "level with \(name($0.id))")
                    : String(localized: "\(FriendsText.distance(gap)) behind \(name($0.id))")
            },
            trailing.last.map {
                let gap = FriendsText.gap(mine, past: $0.metres)
                return gap == 0
                    ? String(localized: "level with \(name($0.id))")
                    : String(localized: "\(FriendsText.distance(gap)) ahead of \(name($0.id))")
            },
        ].compactMap { $0 }.joined(separator: ", ")
    }

    /// The words on a small trail, so its figure has an owner: "You: 6.4 mi, 2nd of 4".
    /// Nil for a lifter who isn't on it, because friends don't see their days.
    static func own(_ week: FriendsWeek, me: String?) -> String? {
        guard week.walkers.contains(where: { $0.id == me }) else { return nil }
        let standing = TrailStanding(week, me: me, names: [:])
        guard let place = standing.place else { return String(localized: "You: \(standing.distance)") }
        return String(localized: "You: \(standing.distance), \(place.prefix(1).lowercased() + place.dropFirst())")
    }

    private static let ordinals: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter
    }()

    private static func ordinal(_ number: Int) -> String {
        ordinals.string(from: NSNumber(value: number)) ?? "\(number)"
    }
}
