/// How pounds read in Topset's voice: 185 → "185", 187.5 → "187.5". Never
/// "kg", never trailing zeros. Matches `lb()` in packages/training.
public func poundsText(_ value: Double) -> String {
    decimalText(value)
}

/// A number the way JavaScript prints it after rounding to two places, so
/// sentences match the TypeScript math word for word: 8.5 → "8.5", 9 → "9".
public func decimalText(_ value: Double) -> String {
    let rounded = roundHalfUp(value * 100) / 100
    if rounded == rounded.rounded(.towardZero), abs(rounded) < 1e15 {
        return String(Int(rounded))
    }
    return String(rounded)
}
