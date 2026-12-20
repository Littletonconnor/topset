import DesignSystem
import SwiftUI
import Training

/// The second page: each whole mile (or km) with its time and heart rate, and
/// the one you're on with its time so far.
struct LiveRunSplits<Header: View>: View {
    let track: RunTrack
    let reading: LiveRunReading
    let header: Header

    var body: some View {
        let mile = reading.unit == .mi
        let splits = Array(track.splits(unitMetres: reading.unit.metres).prefix(reading.wholeSplits))
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s3) {
                header
                Text("Splits").font(.topsetTitle1).foregroundStyle(Palette.ink)
                Card {
                    VStack(alignment: .leading, spacing: 0) {
                        Grid(alignment: .leading, horizontalSpacing: Space.s4, verticalSpacing: Space.s3) {
                            GridRow {
                                Text(mile ? "Mile" : "Km")
                                Text("Time")
                                Text("Heart rate").gridColumnAlignment(.trailing)
                            }
                            .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                            ForEach(Array(splits.enumerated()), id: \.offset) { index, split in
                                GridRow {
                                    Text(verbatim: "\(index + 1)").foregroundStyle(Palette.ink2)
                                    Text(verbatim: timeText(split.seconds)).font(.topsetTitle3).monospacedDigit()
                                    Text(verbatim: split.avgBpm.map { "\($0) bpm" } ?? "")
                                        .foregroundStyle(Palette.dataHRV).monospacedDigit()
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        current(mile: mile)
                    }
                }
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s4)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// The mile (or km) you're on and how long it has run so far.
    private func current(mile: Bool) -> some View {
        HStack {
            Text(mile ? "Mile \(reading.wholeSplits + 1)" : "Km \(reading.wholeSplits + 1)")
                .font(.topsetHeadline)
            Spacer()
            Text("\(timeText(reading.splitSeconds)) so far").foregroundStyle(Palette.ink2).monospacedDigit()
        }
        .padding(.top, Space.s3)
        .accessibilityElement(children: .combine)
    }
}
