import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// A muscle's weekly sets in the plan against its range: "Back", "1.5 to go",
/// and a slim bar with the range shaded. A tap changes its sets, so the row
/// says how far off it is rather than leaving the sum to the lifter.
struct MuscleSetsRow: View {
    let line: WeeklyCheckIn.MuscleLine
    /// The sets every bar on the screen ends at, so rows compare.
    let top: Double

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            RangeHeading(name, sets: line.sets, range: range)
            RangeBar(sets: line.sets, range: range, top: top).frame(height: 6)
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: RangeHeading.spoken(name, sets: line.sets, range: range)))
    }

    private var name: String { PlanReview.name(line.group) }
    private var range: ClosedRange<Double> { Self.range(line) }

    private static func range(_ line: WeeklyCheckIn.MuscleLine) -> ClosedRange<Double> {
        line.band.min...max(line.band.min, line.band.max)
    }

    /// The muscles off their range, the furthest first, and the ones in it.
    static func split(
        _ lines: [WeeklyCheckIn.MuscleLine]
    ) -> (off: [WeeklyCheckIn.MuscleLine], inRange: [WeeklyCheckIn.MuscleLine]) {
        let away = { (line: WeeklyCheckIn.MuscleLine) in
            max(line.band.min - line.sets, line.sets - line.band.max, 0)
        }
        let off = lines.filter { away($0) > 0 }.sorted { away($0) > away($1) }
        return (off, lines.filter { away($0) == 0 })
    }

    /// Where every bar ends: past the highest range, and past the most sets.
    static func top(_ lines: [WeeklyCheckIn.MuscleLine]) -> Double {
        RangeBar.top(sets: lines.map(\.sets), ranges: lines.map(range))
    }

    /// "Shoulders and calves are low", "Back is high"; the muscles under their range first.
    static func summary(_ lines: [WeeklyCheckIn.MuscleLine]) -> String {
        let names = { (group: [WeeklyCheckIn.MuscleLine]) in
            group.enumerated().map { index, line in
                let name = PlanReview.name(line.group)
                return index == 0 ? name : name.lowercased()
            }.formatted(.list(type: .and))
        }
        let off = split(lines).off
        let low = off.filter { $0.sets < $0.band.min }
        let high = off.filter { $0.sets > $0.band.max }
        // Named while they fit one line; past two, how many.
        if low.count > 2 { return String(localized: "\(low.count) muscles are low") }
        if !low.isEmpty {
            return low.count == 1 && !names(low).hasSuffix("s")
                ? String(localized: "\(names(low)) is low") : String(localized: "\(names(low)) are low")
        }
        if high.count > 2 { return String(localized: "\(high.count) muscles are high") }
        if !high.isEmpty {
            return high.count == 1 && !names(high).hasSuffix("s")
                ? String(localized: "\(names(high)) is high") : String(localized: "\(names(high)) are high")
        }
        return inRangeText(lines.count, of: lines.count)
    }

    /// "6 in range", "All 8 in range".
    static func inRangeText(_ count: Int, of total: Int) -> String {
        count == total ? String(localized: "All \(count) in range") : String(localized: "\(count) in range")
    }
}
