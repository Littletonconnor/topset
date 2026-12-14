/// True RPE: rate of perceived exertion on the reps-in-reserve scale.
/// Whole numbers from 6 to 10. Stored raw on each working set; warm-ups
/// never carry one.
public enum RPE {
    /// Every value the scale allows, in order.
    public static let values: [Double] = [6, 7, 8, 9, 10]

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
