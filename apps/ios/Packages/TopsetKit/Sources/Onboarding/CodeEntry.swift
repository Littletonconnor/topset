import Foundation

/// The six digits on the code screen, however they arrive: typed, pasted
/// ("418 207"), or filled in by iOS from Mail.
struct CodeEntry: Equatable {
    static let length = 6

    private(set) var digits = ""

    init(_ text: String = "") {
        update(text)
    }

    /// Keeps ASCII digits only, at most six.
    mutating func update(_ text: String) {
        digits = String(text.filter { $0.isASCII && $0.isNumber }.prefix(Self.length))
    }

    var isComplete: Bool { digits.count == Self.length }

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
