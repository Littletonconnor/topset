import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// A muscle's weekly sets in the plan as plates: "Shoulders", "8 sets, aim
/// for 10". A tap changes its sets, so the row says where to go.
struct MuscleSetsRow: View {
    let line: WeeklyCheckIn.MuscleLine
    /// The most plates of any row on the screen, so rows compare.
    let most: Int

    var body: some View { MuscleSleeve(Self.row(line), most: most) }

    private static func row(_ line: WeeklyCheckIn.MuscleLine) -> MuscleSleeve.Row {
        .init(
            PlanReview.name(line.group), exerciseID: line.group.liftID, after: line.sets,
            range: line.band.min...max(line.band.min, line.band.max))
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

    static func most(_ lines: [WeeklyCheckIn.MuscleLine]) -> Int { MuscleSleeves.most(lines.map(row)) }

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
