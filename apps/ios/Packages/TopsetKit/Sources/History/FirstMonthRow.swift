import DesignSystem
import Store
import SwiftUI
import Training

/// One lift of the first month: what it gained since day 1 and where it is now, or what to go for next time when it
/// didn't go up.
struct FirstMonthRow: View {
    let lift: FirstMonth.Lift
    /// "80 × 11", when the lift is still to go up.
    let next: String?

    var body: some View {
        let row = FirstMonthText.row(lift)
        LiftGainRow(
            lift.id, name: Catalog.name(lift.id), gained: row.gained, detail: row.detail,
            now: row.now ?? next.map(Self.goal))
    }

    static func goal(_ next: String) -> String { String(localized: "Go for \(next)") }
}
