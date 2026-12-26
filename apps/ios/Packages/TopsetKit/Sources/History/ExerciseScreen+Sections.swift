import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The words under a lift's sky: how sure Topset is of it, its pinned note, and since when.
extension ExerciseScreen {
    var hasNotes: Bool { pinned != nil || calibration.flatMap { Self.calibrationWords($0.state) } != nil }

    /// "Finding its weight" and the pinned note.
    var notes: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if let words = calibration.flatMap({ Self.calibrationWords($0.state) }) {
                Badge(verbatim: words)
            }
            if let pinned { PinnedNote(text: pinned) }
        }
        .accessibilityElement(children: .combine)
    }

    /// "Finding its weight" or "Its weight is settling in"; nil once Topset knows the lift.
    static func calibrationWords(_ state: CalibrationState) -> String? {
        switch state {
        case .finding: String(localized: "Finding its weight")
        case .settling: String(localized: "Its weight is settling in")
        case .calibrated: nil
        }
    }

    /// "since Sep 4" this year, "since Dec 22, 2025" before it.
    nonisolated static func since(_ date: Date, now: Date = .now) -> String {
        let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        let day = Date.FormatStyle.dateTime.month(.abbreviated).day()
        let style = thisYear ? day : day.year()
        return "since \(date.formatted(style))"
    }
}
