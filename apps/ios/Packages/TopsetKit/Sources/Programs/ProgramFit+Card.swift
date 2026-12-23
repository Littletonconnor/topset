import DesignSystem
import Training

extension ProgramFit {
    /// The rows as the review's fit check draws them.
    var cardRows: [FitCheckCard.Row] { rows.map(\.card) }
}

extension ProgramFit.Row {
    var card: FitCheckCard.Row { FitCheckCard.Row(title, detail: detail, status: status.rawValue, fix: fix) }
}
