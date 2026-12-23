import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// The week's bar and trail, and each person's colour, worked out from the
/// stored tab: what the card on Today and the Friends screen both draw.
struct FriendsWeek: Equatable {
    /// Each person's colour by athlete id: the lifter is blue, then friends in the order they were added.
    let colors: [String: PlateColor]
    /// The week's Monday, "2026-12-21".
    let monday: String
    /// What each person has put on the bar.
    let owners: [String: Loaded]
    /// What the lifter has put on themselves, which is less than everyone's `done`.
    let mine: Loaded
    /// How many workouts the lifter's own plan holds; nil with no plan.
    let minePlanned: Int?
    /// Each person's own plan this week, where they have one.
    let plans: [String: Int]
    let planned: Int
    let plates: [LoadedBar.Plate]
    /// The newest plate: whose it is, and the day.
    let lastPlate: WeekTogetherRecord.Plate?
    /// Plates with a new best.
    let bests: Int
    let walkers: [TrailWalker]
    /// Everyone's walks and runs since Monday.
    let metres: Double
    /// A group that only walks and runs has no bar.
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
    ///   - sharesDays: whether friends see the lifter's days: with that off they are on neither picture.
    init(tab: FriendsTabRecord, own: OwnWeek, monday: String, sharesDays: Bool = true) {
        let me = tab.people.first(where: \.me)
        let colors = Self.colors(tab.people)
        self.colors = colors
        self.monday = monday

        var week = tab.week?.current(monday: monday)
        if let me, sharesDays {
            week = week?.adding(me.athleteID, days: own.days, metres: own.metres, plan: me.week?.planned)
        }
        let names = Dictionary(tab.people.map { ($0.athleteID, $0.displayName) }) { first, _ in first }
        planned = max(week?.planned ?? 0, week?.plates.count ?? 0)
        plates = (week?.plates ?? []).map { plate in
            LoadedBar.Plate(
                color: colors[plate.athleteID] ?? .black,
                name: FriendsText.firstName(names[plate.athleteID] ?? ""), gold: plate.newBest)
        }
        let owners: [String: Loaded] = (week?.plates ?? []).reduce(into: [:]) { owners, plate in
            owners[plate.athleteID, default: Loaded()].done += 1
            if plate.newBest { owners[plate.athleteID, default: Loaded()].bests += 1 }
        }
        self.owners = owners
        mine = me.flatMap { owners[$0.athleteID] } ?? Loaded()
        minePlanned = me?.week?.planned
        plans = tab.people.reduce(into: [:]) { $0[$1.athleteID] = $1.week?.planned }
        lastPlate = week?.plates.last
        bests = week?.plates.count(where: \.newBest) ?? 0
        var walkers = (week?.distances ?? []).map { TrailWalker(id: $0.athleteID, metres: $0.metres) }
        metres = walkers.map(\.metres).reduce(0, +)
        let goesOut = !walkers.isEmpty || (tab.latest + (tab.mine ?? [])).contains { $0.metres != nil }
        showsBar = planned > 0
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

    var done: Int { plates.count }

    /// "23 mi" for everyone together.
    var distance: String { FriendsText.distance(metres) }

    /// What VoiceOver says for both pictures: "9 of 14 workouts with friends this week. 23 mi walked and run."
    var spoken: String {
        var lines: [String] = []
        if showsBar { lines.append(String(localized: "\(done) of \(planned) workouts with friends this week.")) }
        if showsTrail { lines.append(String(localized: "\(distance) walked and run.")) }
        return lines.joined(separator: " ")
    }

    /// What VoiceOver says on Workout complete: the lifter's own count, then everyone's.
    var spokenAfterWorkout: String {
        let own =
            minePlanned.map {
                String(localized: "Your plate is on. You’ve done \(mine.done) of \($0) workouts this week.")
            }
            ?? String(localized: "Your plate is on. Workouts you’ve done this week: \(mine.done).")
        return "\(own) \(String(localized: "\(done) of \(planned) with friends."))"
    }

    /// This week's Monday, "2026-12-21".
    static func monday(of now: Date = .now) -> String {
        LocalDate.string(for: WeekDays(containing: now).interval.start, calendar: .iso)
    }
}
