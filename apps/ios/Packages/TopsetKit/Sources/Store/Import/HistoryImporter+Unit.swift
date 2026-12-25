import Foundation
import HistoryFiles
import SwiftData
import Training

extension HistoryImporter {
    /// The file in its own unit: its header's, else the one its loads give
    /// away, else the one that agrees with the phone's history, else the
    /// lifter's own. Undo covers the rare file that differs from all of them.
    nonisolated static func settled(
        _ file: HistoryFile, from data: Data, preferred: WeightUnit, snapshot: Snapshot
    ) -> HistoryFile {
        guard file.needsUnit else { return file }
        let own: HistoryFile.Unit = preferred == .kilograms ? .kilograms : .pounds
        let unit = file.unitFromLoads ?? unitFromHistory(file, snapshot: snapshot) ?? own
        // The same bytes just read as pounds, so they read as kilograms too.
        return unit == .kilograms ? (try? HistoryFile.read(data, unit: .kilograms)) ?? file : file
    }

    /// The unit a file with no unit column was in, judged against the phone's
    /// own history: the file's heaviest working set per shared lift, read as
    /// pounds, over the phone's. A median ratio near 1 means pounds; near
    /// 1 / 2.2 means kilograms. Nil when nothing is shared or it's unclear.
    /// Pass the file as read in pounds.
    nonisolated static func unitFromHistory(_ file: HistoryFile, snapshot: Snapshot) -> HistoryFile.Unit? {
        let plan = makePlan(file, snapshot: snapshot)
        var fileBest: [String: Double] = [:]
        for item in file.workouts.flatMap(\.exercises) {
            guard let id = plan.exercise(for: item)?.id else { continue }
            let heaviest = item.sets.filter { !$0.isWarmup }.compactMap(\.loadLb).max() ?? 0
            fileBest[id] = max(fileBest[id] ?? 0, heaviest)
        }
        var phoneBest: [String: Double] = [:]
        for workout in snapshot.existing {
            for set in workout.sets {
                phoneBest[set.exerciseID] = max(phoneBest[set.exerciseID] ?? 0, set.loadLb ?? 0)
            }
        }
        let ratios = fileBest.compactMap { id, load -> Double? in
            guard load > 0, let phone = phoneBest[id], phone > 0 else { return nil }
            return load / phone
        }
        .sorted()
        guard !ratios.isEmpty else { return nil }
        let middle = ratios.count / 2
        let median = ratios.count.isMultiple(of: 2) ? (ratios[middle - 1] + ratios[middle]) / 2 : ratios[middle]
        if (0.85...1.15).contains(median) { return .pounds }
        if (0.40...0.50).contains(median) { return .kilograms }
        return nil
    }
}
