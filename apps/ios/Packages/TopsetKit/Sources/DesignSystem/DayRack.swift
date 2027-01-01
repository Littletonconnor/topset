import Foundation

/// A gym's rack laid out as days: a column for each, named on the beam over them, and a shelf for each person or
/// week, with one thing standing on every day they trained. It says what it shows, so a page needs no line under it.
public nonisolated struct DayRack: Hashable, Sendable {
    /// Whose shelf it is.
    public struct Owner: Hashable, Sendable {
        let id: String
        let isMe: Bool
        /// Their own name, whose initial stands in for a photo where the shelf says "You".
        let fullName: String?

        public init(id: String, isMe: Bool, fullName: String? = nil) {
            self.id = id
            self.isMe = isMe
            self.fullName = fullName
        }
    }

    /// What the front of a shelf says.
    public enum Front: Hashable, Sendable {
        /// Whose it is, with their face at its start.
        case person(name: String, owner: Owner)
        /// The day of the month under each column; nil outside the month. `names` says some in more words, by their
        /// column: "Dec 1" where a month starts.
        case dates([Int?], names: [Int: String] = [:])
    }

    public struct Shelf: Identifiable, Hashable, Sendable {
        public let id: String
        let front: Front
        /// The columns trained on, counted from the left.
        public let trained: Set<Int>
        let color: PlateColor
        /// "Trained 5 of the last 7 days".
        let spoken: String

        public init(id: String, front: Front, trained: Set<Int>, color: PlateColor, spoken: String) {
            self.id = id
            self.front = front
            self.trained = trained
            self.color = color
            self.spoken = spoken
        }
    }

    /// Where today is.
    public enum Now: Hashable, Sendable {
        /// A whole column, whose name stands on white.
        case column(Int)
        /// One date, on white; those after it are quieter.
        case date(Int)
        /// Not on it: a month gone by.
        case none
    }

    /// "Mon", or "M", over each column.
    let days: [String]
    public let shelves: [Shelf]
    let item: RackItem
    let now: Now
    /// The whole rack in a sentence, for one whose shelves mean nothing alone.
    let spoken: String?

    public init(days: [String], shelves: [Shelf], item: RackItem = .kettlebell, now: Now, spoken: String? = nil) {
        self.days = days
        self.shelves = shelves
        self.item = item
        self.now = now
        self.spoken = spoken
    }

    var hasFaces: Bool {
        shelves.contains { if case .person = $0.front { true } else { false } }
    }

    var height: CGFloat {
        DayRackShape(width: 0, columns: days.count, shelves: shelves.count, hasFaces: hasFaces).height
    }
}
