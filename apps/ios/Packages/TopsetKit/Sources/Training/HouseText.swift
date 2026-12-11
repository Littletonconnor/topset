// House notation for numbers a person reads: whole pounds, "×" and "@", a real
// minus sign, "=" for no change. Ported from packages/training/src/display.ts.

public enum HouseText {
    static let minus = "\u{2212}"

    /// 12400 → "12,400".
    public static func pounds(_ value: Double) -> String {
        let sign = value < 0 ? minus : ""
        let digits = String(Int(roundHalfUp(abs(value))))
        var grouped = ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index) % 3 == 0 { grouped.append(",") }
            grouped.append(digit)
        }
        return sign + grouped
    }

    /// A change: "+6", "−9", or "=" for none.
    public static func delta(_ value: Double) -> String {
        if value == 0 { return "=" }
        return value > 0 ? "+\(pounds(value))" : pounds(value)
    }

    /// "315 × 5 @ 8", "315 × 5" without RPE, "× 12" with no load.
    public static func set(loadLb: Double?, reps: Int?, rpe: Double?) -> String {
        let load = loadLb.map { "\(pounds($0)) " } ?? ""
        let repsText = reps.map { "× \($0)" } ?? ""
        let rpeText = rpe.map { " @ \(decimalText($0))" } ?? ""
        return (load + repsText + rpeText).trimmingCharacters(in: " ")
    }

    private static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    /// "2026-11-23" → "23 Nov".
    public static func day(_ localDate: String) -> String {
        let parts = localDate.split(separator: "-")
        guard parts.count == 3, let month = Int(parts[1]), let day = Int(parts[2]), (1...12).contains(month) else {
            return localDate
        }
        return "\(day) \(months[month - 1])"
    }

    /// Hard sets are counted in halves: 9 → "9", 9.5 → "9.5".
    public static func sets(_ value: Double) -> String {
        decimalText(value)
    }
}

extension String {
    /// Trims one character from both ends, without Foundation.
    fileprivate func trimmingCharacters(in character: Character) -> String {
        var slice = Substring(self)
        while slice.first == character { slice = slice.dropFirst() }
        while slice.last == character { slice = slice.dropLast() }
        return String(slice)
    }
}
