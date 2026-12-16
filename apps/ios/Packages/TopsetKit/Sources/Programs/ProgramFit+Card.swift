import DesignSystem
import Training

extension ProgramFit {
    /// The rows as the review's fit check draws them.
    var cardRows: [FitCheckCard.Row] {
        rows.map { FitCheckCard.Row($0.title, detail: $0.detail, status: $0.status.rawValue, fix: $0.fix) }
    }
}
