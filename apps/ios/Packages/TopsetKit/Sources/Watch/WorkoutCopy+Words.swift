import Foundation
import SwiftUI
import Training
import WatchSync

extension SetPlace {
    /// "Set 2 of 3", "Warm-up", "Set 2B".
    var title: String {
        switch kind {
        case .mini: return String(localized: "Mini set")
        case .drop: return String(localized: "Drop")
        case .warmUp:
            return count > 1 ? String(localized: "Warm-up \(number) of \(count)") : String(localized: "Warm-up")
        case .working:
            if let letter { return String(localized: "Set \(number)\(letter)") }
            return count > 1 ? String(localized: "Set \(number) of \(count)") : String(localized: "Set \(number)")
        }
    }
}

extension WorkoutCopy {
    /// "Set 3 of 3 · 230 × 5", with the lift's name when it is another one.
    var upNext: String? {
        guard let next, let lift = lift(next.liftID) else { return nil }
        let figure = lift.columns.figure(of: next.figure)
        return next.liftID == lastLogged?.liftID ? "\(place(of: next).title) · \(figure)" : "\(lift.name) · \(figure)"
    }
}
