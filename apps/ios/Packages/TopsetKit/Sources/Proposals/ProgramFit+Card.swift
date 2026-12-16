import Contracts
import DesignSystem
import Store
import SwiftData
import Training

extension ProgramFit {
    /// The fit check for `plan`, from the lifter and gym on this phone.
    @MainActor
    static func check(_ plan: ProgramSpec, in context: ModelContext) -> ProgramFit {
        let athlete = Profile(context: context).current()
        return ProgramFit(plan: plan, context: ProgramFit.context(for: plan, athlete: athlete, in: context))
    }

    /// The rows as the review's fit check card draws them.
    var cardRows: [FitCheckCard.Row] {
        rows.map { row in
            let status: FitCheckCard.Status =
                switch row.status {
                case .ok: .ok
                case .fix: .fix
                case .note: .note
                }
            return FitCheckCard.Row(row.title, detail: row.detail, status: status, fix: row.fix)
        }
    }
}
