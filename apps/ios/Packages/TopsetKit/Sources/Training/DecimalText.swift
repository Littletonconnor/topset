/// A number the way JavaScript prints it after rounding to two places, so
/// sentences match the TypeScript math word for word: 8.5 → "8.5", 9 → "9".
public func decimalText(_ value: Double) -> String {
    let rounded = roundHalfUp(value * 100) / 100
    if rounded == rounded.rounded(.towardZero), abs(rounded) < 1e15 {
        return String(Int(rounded))
    }
    return String(rounded)
}
