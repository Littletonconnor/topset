import DesignSystem
import Store
import Training

extension [ProgramFit.Finding] {
    /// "Fits your week" or "2 things to fix".
    var headline: String {
        let toFix = count { $0.row.status == .fix }
        return toFix == 0 ? "Fits your week" : "\(toFix) \(toFix == 1 ? "thing" : "things") to fix"
    }
}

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
