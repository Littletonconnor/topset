import Foundation

/// GET /v1/friends/people: how many lifters use Topset, and everyone who can be asked to be friends.
/// `FindPeople` in packages/schema/src/findPeople.ts.
public struct FindPeopleRecord: Codable, Hashable, Sendable {
    /// Someone by first name and last initial, and nothing else about them.
    public struct Person: Codable, Hashable, Sendable, Identifiable {
        public var athleteID: String
        /// "Sam R.".
        public var name: String
        public var standing: FriendOfFriendRecord.Standing
        /// The lifter's friends who know them too, only where two names in the list read the same.
        public var also: [String]

        public var id: String { athleteID }

        enum CodingKeys: String, CodingKey {
            case name, standing, also
            case athleteID = "athlete_id"
        }

        public init(
            athleteID: String, name: String, standing: FriendOfFriendRecord.Standing = .stranger, also: [String] = []
        ) {
            self.athleteID = athleteID
            self.name = name
            self.standing = standing
            self.also = also
        }
    }

    /// Every lifter with an account, this one included.
    public var lifters: Int
    /// A to Z.
    public var people: [Person]
    /// Lifters whose own app hasn't told them yet that they will be listed.
    public var toCome: Int

    enum CodingKeys: String, CodingKey {
        case lifters, people
        case toCome = "to_come"
    }

    public init(lifters: Int, people: [Person], toCome: Int = 0) {
        self.lifters = lifters
        self.people = people
        self.toCome = toCome
    }

    /// The same list with these people shown as asked.
    public func asking(_ ids: Set<String>) -> FindPeopleRecord {
        var asked = self
        for index in asked.people.indices
        where ids.contains(asked.people[index].athleteID) && asked.people[index].standing == .stranger {
            asked.people[index].standing = .asked
        }
        return asked
    }

    /// The same list without these people, whom the lifter hid.
    public func without(_ ids: Set<String>) -> FindPeopleRecord {
        var rest = self
        rest.people.removeAll { ids.contains($0.athleteID) }
        return rest
    }
}
