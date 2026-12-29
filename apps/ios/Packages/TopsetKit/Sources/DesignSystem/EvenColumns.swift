import SwiftUI

/// Views side by side in columns of one width. Left to itself it is as wide as its widest view in every column, so a
/// `ViewThatFits` around it knows when one of them would be cut.
nonisolated struct EvenColumns: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let count = CGFloat(max(subviews.count, 1))
        let width = proposal.width ?? (subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0) * count
        let column = ProposedViewSize(width: width / count, height: nil)
        return CGSize(width: width, height: subviews.map { $0.sizeThatFits(column).height }.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let column = bounds.width / CGFloat(max(subviews.count, 1))
        for (index, view) in subviews.enumerated() {
            view.place(
                at: CGPoint(x: bounds.minX + column * CGFloat(index), y: bounds.minY),
                proposal: ProposedViewSize(width: column, height: bounds.height))
        }
    }
}
