import Contracts
import Foundation
import Store
import Training

/// One friend's row: their newest workout in a few words, or this week's
/// days while they have shared none.
struct FriendNews: Identifiable, Equatable {
    let friend: FriendRecord
    let workout: FriendWorkoutRecord?

    var id: String { friend.athleteID }
    var name: String { FriendsText.firstName(friend.displayName) }

    /// The best thing in the workout: a lift with a new best, else its first lift; nil for a run or a walk.
    var lift: FriendLiftRecord? {
        guard let workout, workout.metres == nil else { return nil }
        return workout.lifts.first(where: \.newBest) ?? workout.lifts.first
    }

    /// "Push · Yesterday" or "3.1 mi walk · Today"; a friend with no workouts to show has their week.
    func line(now: Date = .now) -> String? {
        workout == nil ? FriendsText.week(friend.week) : lastWorkout(now: now).joined(separator: " · ")
    }

    /// "Push" and "Today": their newest workout and its day; empty without one.
    func lastWorkout(now: Date = .now) -> [String] {
        workout.map { [FriendNews.title($0), FriendsText.day($0.localDate, now: now)] } ?? []
    }

    /// "Bench Press 205 × 6" when the workout had a new best.
    var best: String? { lift.flatMap { $0.newBest ? FriendNews.best($0) : nil } }

    /// Everyone the lifter added: whoever trained last first, then by the
    /// server's order, how much of their plan they have done.
    ///
    /// - Parameter lastDays: the day of each person's newest plate, which someone who hides their workouts still has.
    static func all(_ tab: FriendsTabRecord, lastDays: [String: String] = [:]) -> [FriendNews] {
        let newest = Dictionary(tab.latest.map { ($0.athleteID, $0) }) { first, _ in first }
        let friends = tab.people.filter { !$0.me }.map { FriendNews(friend: $0, workout: newest[$0.athleteID]) }
        let ranked = tab.latest.map(\.athleteID)
        let placed = friends.enumerated().map { place, news in
            (
                news: news, day: max(lastDays[news.id] ?? "", news.workout?.localDate ?? ""),
                rank: ranked.firstIndex(of: news.id) ?? ranked.count + place
            )
        }
        return placed.sorted { one, two in
            one.day == two.day ? one.rank < two.rank : one.day > two.day
        }.map(\.news)
    }

    /// "Push", "3.1 mi walk" or "3.1 mi run".
    static func title(_ workout: FriendWorkoutRecord) -> String {
        guard let metres = workout.metres else { return workout.name }
        let distance = FriendsText.distance(metres)
        return walked(workout) ? String(localized: "\(distance) walk") : String(localized: "\(distance) run")
    }

    /// "Riley trained Push", "Riley trained" for a workout with no name of its own, "Maya walked 3.1 mi" or "Maya ran 3.1 mi".
    static func headline(_ workout: FriendWorkoutRecord) -> String {
        let name = FriendsText.firstName(workout.displayName)
        guard let metres = workout.metres else {
            return workout.name == WorkoutLog.unnamed
                ? String(localized: "\(name) trained") : String(localized: "\(name) trained \(workout.name)")
        }
        let distance = FriendsText.distance(metres)
        return walked(workout)
            ? String(localized: "\(name) walked \(distance)") : String(localized: "\(name) ran \(distance)")
    }

    /// A friend's newest workout when the lifter cheered the one before it,
    /// from today or yesterday: the cheer was waiting for this one.
    static func landed(_ tab: FriendsTabRecord, today: String) -> FriendWorkoutRecord? {
        guard let day = LocalDate.date(from: today),
            let cutoff = Calendar.current.date(byAdding: .day, value: -1, to: day)
        else { return nil }
        let since = LocalDate.string(for: cutoff)
        return tab.latest.first { workout in
            guard workout.metres == nil, workout.localDate >= since else { return false }
            let theirs = tab.latest.filter { $0.athleteID == workout.athleteID }
            guard theirs.first(where: { $0.metres == nil }) == workout else { return false }
            // Everything back to the workout before: a walk between them used no cheer up.
            let earlier = theirs.drop { $0 != workout }.dropFirst()
            let before = earlier.firstIndex { $0.metres == nil }.map { earlier[...$0] } ?? earlier
            return before.contains(where: \.cheered)
        }
    }

    /// "Riley trained with your cheer".
    static func withCheer(_ workout: FriendWorkoutRecord) -> String {
        String(localized: "\(FriendsText.firstName(workout.displayName)) trained with your cheer")
    }

    /// "Bench Press 205 × 6", or the lift alone for a friend who hides weights.
    static func best(_ lift: FriendLiftRecord, unit: WeightUnit = .current) -> String {
        let name = Catalog.name(lift.exerciseID)
        guard let top = lift.topSet else { return name }
        return "\(name) \(loadLabel(top.loadLb, unit: unit)) × \(top.reps)"
    }

    private static func walked(_ workout: FriendWorkoutRecord) -> Bool {
        workout.lifts.contains { RunExercises.isWalk($0.exerciseID) }
    }
}
