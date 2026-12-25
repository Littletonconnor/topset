import Foundation
import HistoryFiles
import Training

/// The words on the page that checks what the pictures said.
enum PicturesText {
    /// "185 lb × 8, 8, 7": sets at one weight share it. "× 12, 10" with none.
    static func sets(_ sets: [PictureLog.LoggedSet]) -> String {
        var groups: [(load: Double?, reps: [String])] = []
        for set in sets {
            if let last = groups.last, last.load == set.loadLb {
                groups[groups.count - 1].reps.append("\(set.reps)")
            } else {
                groups.append((set.loadLb, ["\(set.reps)"]))
            }
        }
        return groups.map { group in
            (group.load.map { loadLabel($0) + " " } ?? "") + "× " + group.reps.joined(separator: ", ")
        }
        .joined(separator: " · ")
    }

    /// The one thing to do before adding.
    static func hint(_ log: PictureLog) -> LocalizedStringResource {
        if log.workouts.contains(where: { $0.day == nil }) {
            "Choose the day for each workout. Tap a lift to fix it."
        } else if log.unsureSets > 0 {
            "Tap a lift to fix it. ^[\(log.unsureSets) set](inflect: true) to check."
        } else {
            "Tap a lift to fix it."
        }
    }
}
