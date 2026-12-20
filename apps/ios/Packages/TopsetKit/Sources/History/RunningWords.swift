import Foundation
import Training

/// The words the Running page uses, or the Walking page's for walks and hikes.
struct RunningWords {
    let walks: Bool

    var title: String { walks ? String(localized: "Walking") : String(localized: "Running") }

    var emptyTitle: String {
        walks ? String(localized: "Your walks show here") : String(localized: "Your runs show here")
    }

    var emptyDetail: String {
        walks
            ? String(
                localized:
                    "Start a walk from Programs, or let walks and hikes your watch saves to Apple Health come in.")
            : String(localized: "Start a run from Programs, or let runs your watch saves to Apple Health come in.")
    }

    var list: String { walks ? String(localized: "Walks") : String(localized: "Runs") }

    /// "1 run", "3 walks".
    func count(_ number: Int) -> String {
        switch (walks, number == 1) {
        case (false, true): String(localized: "1 run")
        case (false, false): String(localized: "\(number) runs")
        case (true, true): String(localized: "1 walk")
        case (true, false): String(localized: "\(number) walks")
        }
    }

    func chartLabel(_ unit: RunUnit) -> String {
        switch (walks, unit == .mi) {
        case (false, true): String(localized: "Mile time, each run")
        case (false, false): String(localized: "Km time, each run")
        case (true, true): String(localized: "Mile time, each walk")
        case (true, false): String(localized: "Km time, each walk")
        }
    }
}
