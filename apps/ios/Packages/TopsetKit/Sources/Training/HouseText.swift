// House notation for numbers a person reads: loads in the lifter's unit, "×" and "@", a real
// minus sign, "=" for no change. Ported from packages/training/src/display.ts.

public enum HouseText {
    static let minus = "\u{2212}"

    /// A load in the lifter's unit, in house notation. Pounds read whole and
    /// grouped: 12400 → "12,400". Kilograms keep the plates' fractions: 102.5 →
    /// "102.5", and whole kilograms read like pounds.
    public static func load(_ pounds: Double, unit: WeightUnit = .current, whole: Bool = false) -> String {
        let value = unit.fromPounds(pounds)
        if whole { return grouped(value) }
        let hundredths = roundHalfUp(abs(value) * 100)
        if unit == .kilograms, hundredths.truncatingRemainder(dividingBy: 100) != 0 {
            return (value < 0 ? minus : "") + decimalText(abs(value))
        }
        return grouped(value)
    }

    /// 12400 → "12,400", rounded to a whole number.
    static func grouped(_ value: Double) -> String {
        let sign = value < 0 ? minus : ""
        let digits = String(Int(roundHalfUp(abs(value))))
        var grouped = ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index) % 3 == 0 { grouped.append(",") }
            grouped.append(digit)
        }
        return sign + grouped
    }

    /// A change in the lifter's unit: "+6", "−9", or "=" for none.
    public static func delta(_ pounds: Double, unit: WeightUnit = .current, whole: Bool = false) -> String {
        if pounds == 0 { return "=" }
        let text = load(pounds, unit: unit, whole: whole)
        return pounds > 0 ? "+\(text)" : text
    }

    /// "315 × 5 @ 8", "315 × 5" without RPE, "× 12" with no load; "315 × 5, 2 left" in a lifter's first year.
    public static func set(loadLb: Double?, reps: Int?, rpe: Double?, unit: WeightUnit = .current) -> String {
        let loadText = loadLb.map { "\(Self.load($0, unit: unit)) " } ?? ""
        let repsText = reps.map { "× \($0)" } ?? ""
        let rpeText = rpe.map(EffortScale.current.after) ?? ""
        return (loadText + repsText + rpeText).trimmingCharacters(in: " ")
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
