import Foundation

/// One person's week of a program as a loading pin: a plate for each workout done, in the order they did
/// them, then an empty place for each one still to do.
public struct WeekPin: Identifiable, Equatable, Sendable {
    /// A workout of the week.
    public struct Place: Identifiable, Equatable, Sendable {
        public let id: String
        public let name: String
        public let isDone: Bool

        public init(id: String, name: String, isDone: Bool) {
            self.id = id
            self.name = name
            self.isDone = isDone
        }
    }

    /// Whose pin it is.
    public enum Owner: Equatable, Sendable {
        case me
        case friend
        /// Nobody's yet: the place a friend takes by starting.
        case open
    }

    public let id: String
    public let owner: Owner
    /// "Maya"; under the face.
    public let name: String
    /// "Week 1 of 8", under the name; nil when it says nothing new.
    public let detail: String?
    public let color: PlateColor
    public let places: [Place]

    public init(id: String, owner: Owner, name: String, detail: String? = nil, color: PlateColor, places: [Place]) {
        self.id = id
        self.owner = owner
        self.name = name
        self.detail = detail
        self.color = color
        self.places = places
    }

    var done: Int { places.count(where: \.isDone) }
}
