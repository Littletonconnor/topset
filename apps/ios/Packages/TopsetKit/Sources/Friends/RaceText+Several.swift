import Foundation

/// What a challenge with several friends says: who is in it, and the lifter's
/// place among them. Three names at most, then how many there are.
extension RaceText {
    private static let mostNames = 3

    /// "Maya", "Maya and Riley", "Maya, Riley, and Jo", "5 friends".
    static func who(_ others: [Race.Side]) -> String { who(others.map(\.firstName)) }

    static func who(_ names: [String]) -> String {
        names.count > mostNames ? String(localized: "\(names.count) friends") : names.formatted(.list(type: .and))
    }

    /// The button that starts one: "Challenge Maya", "Challenge 3 friends".
    static func challenge(_ names: [String]) -> String {
        names.count == 1
            ? String(localized: "Challenge \(names[0])") : String(localized: "Challenge \(names.count) friends")
    }

    /// "You and Riley", "You, Maya, and Riley", "You and 5 friends".
    static func youAnd(_ race: Race) -> String {
        listed(String(localized: "You"), race.others)
    }

    /// Whom an invite was for, after "Maya challenged": "you", "you, Riley, and Jo", "you and 5 others".
    static func asked(_ race: Race) -> String {
        let you = String(localized: "you")
        return race.more.count < mostNames
            ? ([you] + race.more.map(\.firstName)).formatted(.list(type: .and))
            : String(localized: "you and \(race.more.count) others")
    }

    private static func listed(_ first: String, _ others: [Race.Side]) -> String {
        others.isEmpty
            ? first
            : others.count > mostNames
                ? String(localized: "\(first) and \(others.count) friends")
                : ([first] + others.map(\.firstName)).formatted(.list(type: .and))
    }

    /// "You’re 2nd of 4", "You’re tied for 1st of 4", "You’re all level".
    static func place(_ race: Race) -> String {
        let placed = Race.placed(race.sides, kind: race.kind)
        let mine = placed.first { $0.side.me }?.place ?? 1
        let level = placed.count { $0.place == mine }
        if level == placed.count { return String(localized: "You’re all level") }
        let place = ordinal(mine)
        return level > 1
            ? String(localized: "You’re tied for \(place) of \(placed.count)")
            : String(localized: "You’re \(place) of \(placed.count)")
    }

    /// "1st" to "10th", as many as one challenge holds.
    static func ordinal(_ place: Int) -> String {
        let ordinals = [
            String(localized: "1st"), String(localized: "2nd"), String(localized: "3rd"), String(localized: "4th"),
            String(localized: "5th"), String(localized: "6th"), String(localized: "7th"), String(localized: "8th"),
            String(localized: "9th"), String(localized: "10th"),
        ]
        return ordinals.indices.contains(place - 1) ? ordinals[place - 1] : "\(place)"
    }

    /// One end of the rope: "You and Riley", "Maya and Jo".
    static func who(_ end: RaceRope.End) -> String {
        end.sides.first?.me == true ? listed(String(localized: "You"), Array(end.sides.dropFirst())) : who(end.sides)
    }

    /// What that end has done of its own plans: "48% done".
    static func done(_ end: RaceRope.End) -> String {
        String(localized: "\(Int((end.share * 100).rounded()))% done")
    }

    /// A figure on a line of its own: "31 of 52 sets", "3 of 4 workouts", "+3.2%", "6.4 mi · 4 mi head start".
    static func counted(_ side: Race.Side, kind: Race.Kind) -> String {
        let figure = figure(side, kind: kind)
        guard kind == .workouts else {
            return kind == .distance
                ? [figure, headStart(side)].compactMap { $0 }.joined(separator: " · ") : figure
        }
        return side.sets == nil
            ? String(localized: "\(figure) workouts") : String(localized: "\(figure) sets")
    }
}
