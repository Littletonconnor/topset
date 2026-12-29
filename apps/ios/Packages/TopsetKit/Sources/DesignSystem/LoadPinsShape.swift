import CoreGraphics

/// Where a lift's pins and their plates go on a page.
nonisolated struct LoadPinsShape: Equatable {
    let width: CGFloat
    let pins: Int

    /// Clear ground after the last pin, where the lifter stands.
    static let trailing: CGFloat = 164
    /// A number's middle, and the top of the pins under it.
    static let number: CGFloat = 9
    static let top: CGFloat = 20
    /// The top of a full stack: its pin always shows over it.
    private static let full: CGFloat = 28
    private static let gap: CGFloat = 1
    /// A gain too small to see is drawn this tall.
    private static let thin: CGFloat = 4

    /// From one pin to the next.
    var column: CGFloat {
        min(max(width - LoadPins.leading - Self.trailing, 0) / CGFloat(max(pins, 1)), 54)
    }

    /// How wide a plate is.
    var plate: CGFloat { min(column * 0.8, 40) }
    var reach: CGFloat { column * CGFloat(pins) }

    func across(_ pin: Int) -> CGFloat { LoadPins.leading + column * (CGFloat(pin) + 0.5) }

    /// Each plate from its top to its bottom edge, the lowest first. The stack is as tall as its value,
    /// so a few pounds show even where they are less than a plate.
    func plates(_ pin: LoadPins.Pin) -> [Range<CGFloat>] {
        guard pin.plates > 0 else { return [] }
        let floor = LoadPins.height - 4
        let whole = (floor - Self.full) * pin.height
        let kept = pin.plates - pin.added
        let gold = pin.added == 0 ? 0 : kept == 0 ? whole : min(max(whole * pin.gold, Self.thin), whole)
        func slabs(_ count: Int, from bottom: CGFloat, tall: CGFloat) -> [Range<CGFloat>] {
            guard count > 0 else { return [] }
            let each = tall / CGFloat(count)
            return (0..<count).map { place in
                let low = bottom - each * CGFloat(place)
                return (low - max(each - Self.gap, each * 0.5))..<low
            }
        }
        return slabs(kept, from: floor, tall: whole - gold) + slabs(pin.added, from: floor - whole + gold, tall: gold)
    }
}
