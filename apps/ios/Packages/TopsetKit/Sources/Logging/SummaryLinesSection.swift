import DesignSystem
import Store
import SwiftUI

/// A titled card of summary lines, Went well or Work on. A line about one
/// lift opens that lift's sheet.
struct SummaryLinesSection: View {
    let title: LocalizedStringKey
    let lines: [WorkoutSummaryText.Line]
    let result: WorkoutResult
    let open: (WorkoutResult.NextTime) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel(title).padding(.horizontal, Space.s1)
            Card {
                VStack(spacing: Space.s3) {
                    ForEach(lines) { line in
                        if line.id != lines.first?.id { Divider() }
                        if let next = lift(line) {
                            Button {
                                open(next)
                            } label: {
                                SummaryLineRow(line: line)
                            }
                            .buttonStyle(.plain)
                        } else {
                            SummaryLineRow(line: line)
                        }
                    }
                }
            }
        }
    }

    private func lift(_ line: WorkoutSummaryText.Line) -> WorkoutResult.NextTime? {
        guard let id = line.exerciseID else { return nil }
        return result.nextTimes.first { $0.exerciseID == id }
    }
}
