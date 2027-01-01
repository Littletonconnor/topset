import Foundation

/// The digits on the code screen, however they arrive: typed, pasted
/// ("418 207"), or filled in by iOS from Mail. Codes have six, or eight once the
/// server says so.
struct CodeEntry: Equatable {
    private static let short = 6
    private static let long = 8

    /// How many digits the code has.
    private(set) var length: Int
    private(set) var digits = ""

    init(_ text: String = "", isLong: Bool = false) {
        length = isLong ? Self.long : Self.short
        update(text)
    }

    /// Keeps ASCII digits only, at most a code's worth. Eight arriving at once, pasted or from Mail, are a long
    /// code, even on a phone that hasn't heard codes got longer.
    mutating func update(_ text: String) {
        let typed = text.filter { $0.isASCII && $0.isNumber }
        if typed.count == Self.long { length = Self.long }
        digits = String(typed.prefix(length))
    }

    var isComplete: Bool { digits.count == length }

    /// The digit in box `index`, or nil while that box is empty.
    func digit(at index: Int) -> Character? {
        guard index >= 0, index < digits.count else { return nil }
        return digits[digits.index(digits.startIndex, offsetBy: index)]
    }
}

/// A new code can be asked for once a minute, which is Supabase's own limit.
enum ResendClock {
    static let wait: TimeInterval = 60

    /// Whole seconds until "Send a new code" works again.
    static func secondsLeft(sentAt: Date, now: Date) -> Int {
        max(0, Int((wait - now.timeIntervalSince(sentAt)).rounded(.up)))
    }

    /// "0:42".
    static func label(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
