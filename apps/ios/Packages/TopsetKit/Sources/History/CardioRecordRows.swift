import DesignSystem
import SwiftUI

/// The records a run, walk or ride still holds, a row each with the gold star.
struct CardioRecordRows: View {
    let records: [CardioRecord]

    var body: some View {
        VStack(spacing: Space.s3) {
            ForEach(records, id: \.title) { record in
                HStack(spacing: Space.s3) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Palette.record)
                        .inFixedShape()
                        .frame(width: 24)
                        .accessibilityHidden(true)
                    SideBySide {
                        Text(verbatim: record.title)
                    } trailing: {
                        Text(verbatim: record.value).monospacedDigit()
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .font(.topsetHeadline)
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .cardSurface()
    }
}
