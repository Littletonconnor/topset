import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// Everyone's bar for the week, the trail they share and each person's colour,
/// worked out from the stored tab: what the card on Today and the Friends screen both draw.
struct FriendsWeek: Equatable {
    /// Each person's colour by athlete id: the lifter is blue, then friends in the order they were added.
    let colors: [String: PlateColor]
    /// The week's Monday, "2026-12-21".
    let monday: String
    /// What each person has put on their bar.
    let owners: [String: Loaded]
    /// A bar each: the lifter first, then whoever trained last. Someone who hides their days has none.
    let bars: [PersonBar]
    /// Every friend, whoever trained last first.
    let friends: [FriendNews]
    /// Each person's own plan this week, where they have one.
    let plans: [String: Int]
    /// The lifter's plan as this phone has it, which a race counts against.
    let ownPlan: Int?
    /// Working sets the lifter has finished this week, as this phone has them.
    let ownSets: Int
    let walkers: [TrailWalker]
    /// Everyone's walks and runs since Monday.
    let metres: Double
    /// A group that only walks and runs has no bars.
    let showsBar: Bool
    /// A group that only lifts has no trail.
    let showsTrail: Bool

    struct Loaded: Equatable {
        var done = 0
        /// Plates with a new best.
        var bests = 0
    }

    static let empty = FriendsWeek(tab: .empty, own: OwnWeek(), monday: "")

    /// - Parameters:
    ///   - own: the lifter's training this week on this phone, for what the server hasn't heard yet.
    ///   - sharesDays: whether friends see the lifter's days: with that off they have no bar and aren't on the trail.
    init(tab: FriendsTabRecord, own: OwnWeek, monday: String, sharesDays: Bool = true) {
        let me = tab.people.first(where: \.me)
        let colors = Self.colors(tab.people)
        self.colors = colors
        self.monday = monday
        ownPlan = own.planned
        ownSets = own.sets

        var week = tab.week?.current(monday: monday)
        if let me, sharesDays {
            week = week?.adding(me.athleteID, days: own.days, metres: own.metres, plan: me.week?.planned)
        }
        let plates = week?.plates ?? []
        let owners: [String: Loaded] = plates.reduce(into: [:]) { owners, plate in
            owners[plate.athleteID, default: Loaded()].done += 1
            if plate.newBest { owners[plate.athleteID, default: Loaded()].bests += 1 }
        }
        self.owners = owners
        plans = tab.people.reduce(into: [:]) { $0[$1.athleteID] = $1.week?.planned }
        let lastDays: [String: String] = plates.reduce(into: [:]) { days, plate in
            days[plate.athleteID] = max(days[plate.athleteID] ?? "", plate.localDate)
        }
        let friends = FriendNews.all(tab, lastDays: lastDays)
        self.friends = friends
        let planned = max(week?.planned ?? 0, plates.count)
        let people = (sharesDays ? [me].compactMap { $0 } : []) + friends.map(\.friend)
        bars =
            planned > 0
            ? people.map { person in
                PersonBar(person, plates: plates, color: colors[person.athleteID] ?? .black)
            }
            .filter { $0.done > 0 || $0.planned != nil } : []
        var walkers = (week?.distances ?? []).map { TrailWalker(id: $0.athleteID, metres: $0.metres) }
        metres = walkers.map(\.metres).reduce(0, +)
        let goesOut = !walkers.isEmpty || (tab.latest + (tab.mine ?? [])).contains { $0.metres != nil }
        showsBar = !bars.isEmpty
        showsTrail = week != nil && (goesOut || planned == 0)
        // The lifter is always on their own trail, at the start until they go out.
        if showsTrail, sharesDays, let me, !walkers.contains(where: { $0.id == me.athleteID }) {
            walkers.append(TrailWalker(id: me.athleteID, metres: 0))
        }
        self.walkers = walkers
    }

    /// Each person's colour by athlete id, the same on every friends screen.
    static func colors(_ people: [FriendRecord]) -> [String: PlateColor] {
        let friends = people.filter { !$0.me }
            .sorted {
                ($0.friendsSince ?? .distantPast, $0.athleteID) < ($1.friendsSince ?? .distantPast, $1.athleteID)
            }
        var colors = people.first(where: \.me).map { [$0.athleteID: PlateColor.blue] } ?? [:]
        for (place, friend) in friends.enumerated() { colors[friend.athleteID] = PlateColor(place: place + 1) }
        return colors
    }

    /// Someone's own bar; nil when they hide their days.
    func bar(of id: String) -> PersonBar? { bars.first { $0.id == id } }

    /// "23 mi" for everyone together.
    var distance: String { FriendsText.distance(metres) }

    /// What VoiceOver says for the pictures on Today: "Workouts this week: You 2 of 4, Riley 1 of 3. 23 mi walked and run together."
    var spoken: String {
        var lines: [String] = []
        if showsBar {
            let each = bars.prefix(WeekBars.shown).map { "\($0.name) \($0.count)" }
            lines.append(String(localized: "Workouts this week: \(each.joined(separator: ", "))."))
        }
        if showsTrail { lines.append(String(localized: "\(distance) walked and run together.")) }
        return lines.joined(separator: " ")
    }

    /// This week's Monday, "2026-12-21".
    static func monday(of now: Date = .now) -> String {
        LocalDate.string(for: WeekDays(containing: now).interval.start, calendar: .iso)
    }
}
