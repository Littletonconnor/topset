// How a run's splits draw as bars, on the finished run and on a past one.

/// One split's bar: how full it draws, and whether it was the fastest whole one.
public struct RunSplitBar: Hashable, Sendable {
    /// 0 to 1.
    public let share: Double
    public let isFastest: Bool

    /// The fastest whole split fills its bar and slower ones draw shorter; a
    /// short last split draws by how much of a mile (or km) it covered.
    public static func bars(_ splits: [RunSplit], unit: RunUnit) -> [RunSplitBar] {
        let whole = splits.filter { isWhole($0, unit: unit) }
        let fastest = whole.min { $0.seconds < $1.seconds }
        return splits.map { split in
            guard isWhole(split, unit: unit), let fastest else {
                return RunSplitBar(share: min(1, max(0, split.metres / unit.metres)), isFastest: false)
            }
            return RunSplitBar(share: fastest.seconds / split.seconds, isFastest: split.seconds == fastest.seconds)
        }
    }

    /// A timed split of a whole mile or km, as the records count one.
    public static func isWhole(_ split: RunSplit, unit: RunUnit) -> Bool {
        split.metres >= unit.metres * RunRecords.wholeSplit && split.seconds > 0
    }
}
