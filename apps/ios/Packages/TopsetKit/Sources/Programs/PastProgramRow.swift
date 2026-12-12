import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// A finished, replaced or ended program.
struct PastProgramRow: View {
    let program: Program

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: program.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
    }

    private var detail: String {
        let weeks = program.current?.plan.weeks ?? 0
        let start = program.calendar?.start.formatted(.dateTime.day().month(.abbreviated)) ?? program.startedOn
        let end = program.endedAt?.formatted(.dateTime.day().month(.abbreviated))
        let span = end.map { "\(start) – \($0)" } ?? "From \(start)"
        let state = program.status == .ended ? "finished" : "replaced"
        return "\(span) · \(weeks) weeks · \(state)"
    }
}
