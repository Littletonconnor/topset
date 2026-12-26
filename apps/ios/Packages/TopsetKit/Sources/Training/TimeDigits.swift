/// A time typed on the set keypad as digits that fill m:ss from the right,
/// the way a microwave takes it: 4 5 is 0:45, 1 3 0 is 1:30, 1 0 0 0 is 10:00.
public enum TimeDigits {
    /// Up to h:mm:ss.
    public static let maxDigits = 6

    /// The seconds the digits mean, or nil for none. Seconds or minutes past
    /// 59 carry over, so "90" is 1:30.
    public static func seconds(_ digits: String) -> Double? {
        let numbers = digits.compactMap(\.wholeNumberValue)
        guard !numbers.isEmpty, numbers.count == digits.count else { return nil }
        let value = numbers.reduce(0) { $0 * 10 + $1 }
        let secs = value % 100
        let mins = (value / 100) % 100
        let hours = value / 10_000
        return Double(hours * 3600 + mins * 60 + secs)
    }

    /// The digits that type a number of seconds: 90 → "130", 45 → "45".
    public static func digits(_ seconds: Double) -> String {
        let whole = Int(max(0, roundHalfUp(seconds)))
        let value = (whole / 3600) * 10_000 + ((whole % 3600) / 60) * 100 + whole % 60
        return String(value)
    }

    /// The digits in what a field holds, "42:10" with a 5 typed after it → "42105".
    public static func typed(_ text: String) -> String {
        String(text.filter(\.isNumber).drop { $0 == "0" }.prefix(maxDigits))
    }

    /// The digits as the field shows them while typing: "45" → "0:45", "130" → "1:30".
    public static func text(_ digits: String) -> String {
        guard !digits.isEmpty else { return "" }
        let padded = String(repeating: "0", count: max(0, 3 - digits.count)) + digits
        let secs = padded.suffix(2)
        let rest = padded.dropLast(2)
        guard rest.count > 2 else { return "\(Int(rest) ?? 0):\(secs)" }
        let mins = rest.suffix(2)
        return "\(Int(rest.dropLast(2)) ?? 0):\(mins):\(secs)"
    }
}
