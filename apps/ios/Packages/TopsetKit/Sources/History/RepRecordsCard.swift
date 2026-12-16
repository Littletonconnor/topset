import DesignSystem
import SwiftUI
import Training

/// The heaviest weight a lifter has done for each rep count, fewest reps
/// first, with the day. A record from the latest session gets a gold dot.
struct RepRecordsCard: View {
    let records: [LiftPageFigures.RepRecord]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(records.enumerated()), id: \.element.id) { index, record in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                row(record)
            }
        }
        .cardSurface()
    }

    private func row(_ record: LiftPageFigures.RepRecord) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            Text(verbatim: "\(record.reps) rep\(record.reps == 1 ? "" : "s")")
                .font(.topsetCallout).foregroundStyle(Palette.ink2)
                .frame(width: 64, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(verbatim: loadText(record.loadLb)).numberStyle(.sm).foregroundStyle(Palette.ink)
                Text(verbatim: WeightUnit.current.symbol).font(.topsetFootnote).foregroundStyle(Palette.ink3)
            }
            Spacer(minLength: Space.s2)
            HStack(spacing: Space.s1) {
                if record.isNew {
                    Circle().fill(Palette.record).frame(width: 7, height: 7)
                }
                Text(record.date, format: .dateTime.month(.abbreviated).day())
            }
            .font(.topsetFootnote).foregroundStyle(record.isNew ? Palette.record : Palette.ink3)
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
        .accessibilityValue(record.isNew ? Text("New record") : Text(verbatim: ""))
    }
}
