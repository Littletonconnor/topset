import Store
import SwiftUI

/// The sheets Home opens itself.
enum HomeSheet: Identifiable {
    case missed(MissedDay)
    case legs(LegsAfterRun)

    var id: String {
        switch self {
        case .missed: "missed-day"
        case .legs: "legs-after-run"
        }
    }
}

extension HomeScreen {
    @ViewBuilder
    func content(for sheet: HomeSheet) -> some View {
        switch sheet {
        case .missed(let missed): MissedDaySheet(missed: missed) { fix(missed, $0) }
        case .legs(let legs): LegsAfterRunSheet(legs: legs) { fix(legs, $0) }
        }
    }
}
