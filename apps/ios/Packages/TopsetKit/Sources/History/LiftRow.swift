import DesignSystem
import SwiftUI

/// One lift of the day: its drawing and name, the lifts it was supersetted
/// with, then its sets as one line per weight with RPE under it, a line per
/// workout led by its start time. On the right, what moved since the lift
/// last ran, a gold PR under it when the day set its best estimate, and the
/// chevron to its page. A lift's first session is its best by default, so it
/// reads First with no PR.
struct LiftRow: View {
    let lift: DaySummary.Lift
    let isBest: Bool
    /// Since the lift's session before this day; nil until it has loaded.
    let change: SessionChange?

    /// At the accessibility text sizes what moved sits under the words, so it lines up with them.
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            ExerciseIcon(lift.id, size: 44)
            SideBySide(alignment: .top) {
                words
            } trailing: {
                moved
            }
            Chevron().padding(.top, 4)
        }
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s3)
        .padding(.vertical, Space.s4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows this lift's history")
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let supersetText = lift.supersetText {
                Text(verbatim: supersetText)
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            ForEach(lift.lines) { line in
                VStack(alignment: .leading, spacing: 2) {
                    if let start = line.startedAt {
                        Text("Started \(start.formatted(date: .omitted, time: .shortened))")
                            .font(.topsetMicro)
                            .foregroundStyle(Palette.ink2)
                            .padding(.top, Space.s1)
                    }
                    SetLineView(line: line.line, style: .callout)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// What moved since last time, and the new best's star.
    private var moved: some View {
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: Space.s1) {
            if let change { ChangeLabel(change: change) }
            // Shown from `isBest` at once; only a loaded First takes it away.
            if (change ?? .same).marksRecord(isBest) { NewBestMark(.star) }
        }
        .padding(.top, 2)
        .motion(.fade, value: change)
    }
}
