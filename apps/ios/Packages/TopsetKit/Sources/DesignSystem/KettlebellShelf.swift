import SwiftUI

/// One shelf of a `KettlebellRack`: a month's workouts, or a kind of cardio's.
public struct KettlebellShelf: Identifiable, Equatable, Sendable {
    public let id: String
    let name: String
    /// A kettlebell for each workout, oldest first: true where it had a new best.
    let bells: [Bool]
    /// "5 h 10 min", at the shelf's far end; the count stands there without it.
    let detail: String?
    let color: PlateColor
    let item: RackItem
    /// How large each plate is, up to 1 for the heaviest; all of them full size without it.
    let sizes: [Double]
    /// Workouts and new bests, where one thing stands for more than one workout.
    let count: Int
    let bests: Int
    /// "14", on the front of the shelf.
    let tally: String

    public init(
        id: String, name: String, bells: [Bool], detail: String? = nil, color: PlateColor,
        item: RackItem = .kettlebell, sizes: [Double] = [], count: Int? = nil, bests: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.bells = bells
        self.detail = detail
        self.color = color
        self.item = item
        self.sizes = sizes
        self.count = count ?? bells.count
        tally = self.count.formatted()
        self.bests = bests ?? bells.count(where: { $0 })
    }
}
