extension HeartZones {
    /// One zone's time, beside the others.
    public struct Bar: Sendable, Equatable {
        public let zone: Int
        /// Its time over the longest zone's, from 0 to 1.
        public let share: Double
        /// "16 min".
        public let text: String
    }

    /// The time in zones 5 to 1, hardest first. Empty unless there are five and some time in one.
    public static func bars(_ seconds: [Int]) -> [Bar] {
        guard seconds.count == 5, let longest = seconds.max(), longest > 0 else { return [] }
        return seconds.enumerated().reversed().map { index, time in
            Bar(zone: index + 1, share: Double(time) / Double(longest), text: lengthText(Double(time)))
        }
    }
}
