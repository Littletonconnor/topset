/// True RPE: rate of perceived exertion on the reps-in-reserve scale.
/// 6, then half steps from 7 to 10. Stored raw on each set.
public enum RPE {
    /// Every value the scale allows, in order.
    public static let values: [Double] = [6, 7, 7.5, 8, 8.5, 9, 9.5, 10]

    public static func isValid(_ value: Double) -> Bool {
        values.contains(value)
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
        case 7.5: "2–3 left"
        case 8: "2 left"
        case 8.5: "1–2 left"
        case 9: "1 left"
        case 9.5: "0–1 left"
        default: "Max"
        }
    }
}
