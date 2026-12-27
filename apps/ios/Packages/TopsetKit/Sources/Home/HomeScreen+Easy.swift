import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Two sets of each lift after time away, or all of them when the lifter says so.
struct EasySets {
    let allSets: Bool
    let toggle: () -> Void
}

extension HomeScreen {
    static let wholeDayKey = "home.wholeDay"

    /// Forgets today's choices, a shorter workout or every set, when the
    /// lifter signs out or deletes their data.
    public static func forgetChoices(in defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: wholeDayKey)
        defaults.removeObject(forKey: ShortState.Pick.key)
    }

    /// Offered on a day Topset made easier; nil on any other.
    var easySets: EasySets? {
        guard today.canBeShort, let opening, opening.isEasy || wantsAllSets else { return nil }
        return EasySets(allSets: wantsAllSets) {
            Motion.animate(.layout) {
                wholeDay = wantsAllSets ? "" : wholeKey(opening.day.dayKey)
                openToday()
            }
        }
    }

    /// The lifter asked for every set of the workout to come, today only.
    private var wantsAllSets: Bool {
        guard let day = today.lineupDay else { return false }
        return wholeDay == wholeKey(day.dayKey)
    }

    private func wholeKey(_ dayKey: String) -> String { "\(dayKey)/\(LocalDate.string(for: now))" }

    /// The workout to come as it would open, and what follows from it: the times it can be cut to and the set to beat.
    func openToday() {
        opening = today.opens(now: now).map { next in
            if case .again(let again) = today { return again.opening(allSets: wantsAllSets) }
            guard let activeProgram else { return OpeningDay(day: next.day) }
            let book = ProgramBook(context: context)
            if case .back(let layoff, _) = today {
                return book.opening(next.day, in: activeProgram, backFrom: layoff, allSets: wantsAllSets)
            }
            return book.opening(next.day, in: activeProgram, on: next.date, allSets: wantsAllSets)
        }
        arrangeShort()
        beat = opening.flatMap { opening in
            // A lighter session has nothing to beat, nor has the first one back.
            guard !opening.isDeload, !opening.isEasy, today.lineupDay != nil else { return nil }
            if case .back = today { return nil }
            if let harder = TodayLineup.fromHarder(opening) { return harder }
            let lineup = Set(opening.day.prescriptions.map(\.exerciseID))
            let lastSets = stats.filter { lineup.contains($0.exerciseID) }.map { ($0.exerciseID, $0.lastSets) }
            return TodayLineup.beat(opening.day, lastSets: Dictionary(lastSets) { first, _ in first })
        }
    }
}
