import Foundation

extension FriendRecord {
    /// "Riley", for a line that says what they did.
    public var firstName: String { displayName.split(separator: " ").first.map(String.init) ?? displayName }

    /// They haven't said their name yet, so there is none to call them by.
    public var isUnnamed: Bool { displayName == AthleteProfileRecord.placeholderName }

    /// Each person's place by athlete id, which picks their colour on every screen: the reader
    /// is 0, then friends in the order they were added.
    public static func places(_ people: [FriendRecord]) -> [String: Int] {
        let friends = people.filter { !$0.me }
            .sorted {
                ($0.friendsSince ?? .distantPast, $0.athleteID) < ($1.friendsSince ?? .distantPast, $1.athleteID)
            }
        var places = people.first(where: \.me).map { [$0.athleteID: 0] } ?? [:]
        for (place, friend) in friends.enumerated() { places[friend.athleteID] = place + 1 }
        return places
    }
}

extension FriendsTabRecord {
    /// Friends who train the lift and show it, in the server's order. The reader isn't among them.
    public func friends(training exerciseID: String) -> [FriendRecord] {
        people.filter { !$0.me && $0.lifts.contains(exerciseID) }
    }
}
