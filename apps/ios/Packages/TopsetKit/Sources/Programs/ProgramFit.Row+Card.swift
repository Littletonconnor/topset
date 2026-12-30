import DesignSystem
import Store
import Training

extension PlanDraft {
    /// The button on a fit check row: makes its fix; nil when only the lifter can choose.
    func fixing(_ finding: ProgramFit.Finding) -> (() -> Void)? {
        guard let repair = finding.repair else { return nil }
        return { [self] in
            switch repair {
            case .plan(let fixed): plan = fixed
            case .swap(let slotKey, let id):
                if let exercise = Catalog.exercise(id) { swap(slotKey, to: exercise) }
            }
        }
    }
}

extension ProgramFit.Row {
    var card: FitCheckCard.Row { FitCheckCard.Row(title, detail: detail, status: status.rawValue, fix: fix) }
}
