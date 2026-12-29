import SwiftUI

/// One shelf of a `KettlebellRack`: a month's workouts, a person's, or a kind of cardio's.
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
    let item: RackItem
    /// How large each plate is, up to 1 for the heaviest; all of them full size without it.
    let sizes: [Double]
    /// Workouts and new bests, where one thing stands for more than one workout.
    let count: Int
    let bests: Int
    /// "14", on the front of the shelf.
    let tally: String

    public init(
        id: String, name: String, bells: [Bool], detail: String? = nil, color: PlateColor, owner: Owner? = nil,
        item: RackItem = .kettlebell, sizes: [Double] = [], count: Int? = nil, bests: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.bells = bells
        self.detail = detail
        self.color = color
        self.owner = owner
        self.item = item
        self.sizes = sizes
        self.count = count ?? bells.count
        tally = self.count.formatted()
        self.bests = bests ?? bells.count(where: { $0 })
    }
}
