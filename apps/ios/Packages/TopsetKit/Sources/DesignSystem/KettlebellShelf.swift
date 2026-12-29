import SwiftUI

/// One shelf of a `KettlebellRack`: a month's workouts, or a person's.
public struct KettlebellShelf: Identifiable, Equatable, Sendable {
    /// Whose shelf it is, when each has a face at its start.
    public struct Owner: Equatable, Sendable {
        let id: String
        let isMe: Bool

        public init(id: String, isMe: Bool) {
            self.id = id
            self.isMe = isMe
        }
    }

    public let id: String
    let name: String
    /// A kettlebell for each workout, oldest first: true where it had a new best.
    let bells: [Bool]
    /// "Upper, today", at the shelf's far end; the count stands there without it.
    let detail: String?
    let color: PlateColor
    let owner: Owner?

    public init(
        id: String, name: String, bells: [Bool], detail: String? = nil, color: PlateColor, owner: Owner? = nil
    ) {
        self.id = id
        self.name = name
        self.bells = bells
        self.detail = detail
        self.color = color
        self.owner = owner
    }
}
