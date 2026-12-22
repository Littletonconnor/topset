/// What Topset says out loud at each mile (or km) of a run or walk.
public enum SplitWords {
    /// "Mile 3. 8 minutes, 52 seconds. Total time, 26 minutes, 10 seconds."
    /// The first one leaves out the total, which is the same time.
    public static func spoken(split: Int, seconds: Double, total: Double, unit: RunUnit) -> String {
        let name = unit == .mi ? "Mile" : "Kilometer"
        let line = "\(name) \(split). \(time(seconds))."
        return split > 1 ? "\(line) Total time, \(time(total))." : line
    }

    /// "1 hour, 4 minutes, 9 seconds", leaving out what is zero.
    static func time(_ seconds: Double) -> String {
        let whole = Int(max(0, roundHalfUp(seconds)))
        let parts = [(whole / 3600, "hour"), (whole % 3600 / 60, "minute"), (whole % 60, "second")]
            .filter { $0.0 > 0 }
            .map { "\($0.0) \($0.1)\($0.0 == 1 ? "" : "s")" }
        return parts.isEmpty ? "0 seconds" : parts.joined(separator: ", ")
    }
}
