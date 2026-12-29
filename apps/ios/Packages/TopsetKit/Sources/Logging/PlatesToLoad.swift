import DesignSystem
import Foundation
import SwiftUI
import Training

/// What to do to a barbell before the next set: the plates to add to each
/// side or take off it when that is all it takes, else everything that goes on
/// each side. Nothing at all when the bar already holds the weight.
struct PlatesToLoad: Equatable {
    enum Move { case add, takeOff, all }

    let move: Move
    /// For one side, in pounds, heaviest first; empty is just the bar.
    let platesLb: [Double]

    /// - Parameter onBarLb: the weight of the set just done on this lift; nil when there is none.
    /// Nil when the bar is right already, or when this gym can't make the weight.
    init?(loadLb: Double, onBarLb: Double? = nil, gym: GymInput) {
        guard let wanted = PlateMath.perSide(loadLb: loadLb, gym: gym) else { return nil }
        guard let onBarLb, let on = PlateMath.perSide(loadLb: onBarLb, gym: gym) else {
            (move, platesLb) = (.all, wanted)
            return
        }
        let missing = Self.less(wanted, on)
        let extra = Self.less(on, wanted)
        if missing.isEmpty, extra.isEmpty { return nil }
        // Down to the bare bar, "Just the bar" says it shorter than each plate.
        if extra.isEmpty {
            (move, platesLb) = (.add, missing)
        } else if missing.isEmpty, !wanted.isEmpty {
            (move, platesLb) = (.takeOff, extra)
        } else {
            (move, platesLb) = (.all, wanted)
        }
    }

    /// The plates in `plates` once those in `others` are taken out of it, one for one.
    private static func less(_ plates: [Double], _ others: [Double]) -> [Double] {
        var left = others
        return plates.filter { plate in
            guard let match = left.firstIndex(of: plate) else { return true }
            left.remove(at: match)
            return false
        }
    }

    var title: String {
        switch move {
        case .add: String(localized: "Add to each side")
        case .takeOff: String(localized: "Take off each side")
        case .all: platesLb.isEmpty ? String(localized: "Just the bar") : String(localized: "Each side")
        }
    }
}

/// "Add to each side" and the plates, each a disc in its own colour with its
/// weight on it, big enough to read from the rack.
struct PlatesLine: View {
    let load: PlatesToLoad

    var body: some View {
        let unit = WeightUnit.current
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s2) {
                title
                Spacer(minLength: Space.s2)
                discs(unit)
            }
            VStack(alignment: .leading, spacing: Space.s2) {
                title
                discs(unit)
            }
        }
        .frame(maxWidth: .infinity, minHeight: HitTarget.min, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    private var title: some View {
        Text(verbatim: load.title).font(.topsetHeadline).foregroundStyle(Palette.ink).fixedSize()
    }

    private func discs(_ unit: WeightUnit) -> some View {
        PlateDiscs(load.platesLb.map { WeightPlate(unit.stamped($0), metric: unit == .kilograms) })
    }

    /// "Add to each side: 25, 2.5".
    private var spoken: String {
        guard !load.platesLb.isEmpty else { return load.title }
        return "\(load.title): \(load.platesLb.map { loadText($0) }.joined(separator: ", "))"
    }
}
