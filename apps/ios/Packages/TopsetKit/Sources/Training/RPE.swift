/// True RPE: rate of perceived exertion on the reps-in-reserve scale.
/// Whole numbers from 6 to 10. Stored raw on each set.
public enum RPE {
    /// Every value the scale allows, in order.
    public static let values: [Double] = [6, 7, 8, 9, 10]

    /// The last warm-up's question on a lift still finding its weight: reps
    /// left, reaching past the scale's "4+". Each answer's rating for the
    /// in-session rule is 10 − reps left, so "5+" is 5 and "8+" is 2; the set
    /// itself stores `warmUpStored`, keeping every logged RPE on the scale.
    public static let warmUpAnswers: [(label: String, rpe: Double)] = [
        ("0", 10), ("1", 9), ("2", 8), ("3", 7), ("4", 6), ("5+", 5), ("8+", 2),
    ]

    /// The answer a warm-up rating came from: "8+" for 2. Nil for any other rating.
    public static func warmUpSaid(_ rating: Double) -> String? {
        warmUpAnswers.first { $0.rpe == rating }?.label
    }

    /// What a warm-up answer saves on the set: the rating, at least 6.
    public static func warmUpStored(_ rating: Double) -> Double {
        max(values[0], rating)
    }

    public static func isValid(_ value: Double) -> Bool {
        values.contains(value)
    }

    /// The scale's value for any rating: a half step rounds up (8.5 → 9),
    /// anything outside 6–10 is nil. Sets logged before the scale went to
    /// whole numbers pass through here before they are shown or sent.
    public static func whole(_ value: Double) -> Double? {
        let rounded = value.rounded()
        return values.contains(rounded) ? rounded : nil
    }

    /// Reps in reserve. RPE 8 means two reps were left, so RIR = 10 − RPE.
    /// RPE 6 is "4 or more" on the scale; the math uses 4.
    public static func repsInReserve(_ rpe: Double) -> Double {
        10 - rpe
    }

    /// The short label under each pill on the RPE strip: "2 left", "Max".
    public static func reserveLabel(_ rpe: Double) -> String {
        switch rpe {
        case 6: "4+ left"
        case 7: "3 left"
        case 8: "2 left"
        case 9: "1 left"
        default: "Max"
        }
    }
}
