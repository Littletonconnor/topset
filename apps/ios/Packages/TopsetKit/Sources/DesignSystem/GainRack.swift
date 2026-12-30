import SwiftUI

/// A plate for each lift that went up, with what went on it stamped on its face and its name on the front of the
/// shelf. Before any has, a plate for each lift with the weight it is at.
public struct GainRack: Equatable, Sendable {
    public struct Plate: Identifiable, Equatable, Sendable {
        public let id: String
        /// "Preacher Curl".
        let name: String
        /// "+25", or "135".
        let figure: String
        /// "lb"; nil for a time.
        let unit: String?
        /// Gold, over blue for one that only says where it is.
        let isGain: Bool
        /// "Machine Preacher Curl, up 5 lb since Dec 8".
        let spoken: String

        public init(id: String, name: String, figure: String, unit: String?, isGain: Bool, spoken: String) {
            self.id = id
            self.name = name
            self.figure = figure
            self.unit = unit
            self.isGain = isGain
            self.spoken = spoken
        }
    }

    /// The most two shelves hold.
    public nonisolated static let most = 8

    let plates: [Plate]
    /// It keeps the height of two shelves, so the page under it never moves when the lifts are read.
    let isTall: Bool

    public init(_ plates: [Plate], isTall: Bool) {
        self.plates = Array(plates.prefix(Self.most))
        self.isTall = isTall || plates.count >= GainRackShape.splitsFrom
    }

    var height: CGFloat { isTall ? GainRackShape.tall : GainRackShape.short }
}
