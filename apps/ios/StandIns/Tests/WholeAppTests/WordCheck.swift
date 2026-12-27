import Foundation
import Training

/// What is wrong with a piece of text a lifter reads, whatever screen it is on.
enum WordCheck {
    static func problems(in text: String, unit: WeightUnit) -> [String] {
        var found: [String] = []
        let other = unit == .kilograms ? #/\d ?(?:lb|lbs)\b|\bpounds\b/# : #/\d ?kg\b|\bkilograms\b/#
        if text.firstMatch(of: other) != nil { found.append("is in the unit this lifter doesn't use") }
        // "1 workouts", but not "0.1 miles", "0 of 1 sets" or "Set 1 sets your loads".
        if let match = text.firstMatch(of: #/(?:^|[^\d.,–×:/-])1 (\p{Ll}+)\b/#), isPlural(match.1),
            text.firstMatch(of: #/\b(?:[Ss]et|[Ww]eek|[Dd]ay|[Ss]tep|of) 1 /#) == nil
        {
            found.append("counts one as many")
        }
        if text.firstMatch(of: #/Optional\(|\bnil\b|\bnan\b|\binf\b|%(?:@|lld|d\b)|\\\(/#.ignoresCase()) != nil {
            found.append("shows a value as code")
        }
        if text.firstMatch(of: #/\d\.\d{3,}/#) != nil { found.append("has a number that isn't rounded") }
        if text.firstMatch(of: #/(?:^|[^\d.,])0 (?:lb|kg)\b/#) != nil {
            found.append("shows no weight as 0: a bodyweight lift reads BW or its reps")
        }
        if text.firstMatch(of: #/(?:^|[^\d-])\d+-\d+(?![\d-])/#) != nil {
            found.append("has a hyphen in a range: use –")
        }
        return found
    }

    private static func isPlural(_ word: Substring) -> Bool {
        word.hasSuffix("s") && !word.hasSuffix("ss") && !["this", "is", "was", "its", "less", "plus"].contains(word)
    }
}
