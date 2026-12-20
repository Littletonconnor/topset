import DesignSystem
import SwiftUI
import Training

/// The first page: the lines a glance needs mid-stride, each one VoiceOver
/// element. A line with nothing to show (no heart rate, no pace yet) is left out.
struct LiveRunFigures<Header: View>: View {
    let reading: LiveRunReading
    let treadmill: Bool
    let header: Header

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header.padding(.bottom, Space.s2)
                if treadmill {
                    RunFigureLine(timeText(reading.seconds), label: Text("Time"), lead: true, paused: reading.paused)
                    heartLine
                } else {
                    RunFigureLine(
                        reading.distanceText, unit: reading.unitText, label: Text("Distance"), lead: true,
                        paused: reading.paused)
                    paceLine
                    heartLine
                    RunFigureLine(timeText(reading.seconds), label: Text("Time"), paused: reading.paused)
                }
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s4)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder private var paceLine: some View {
        let mile = reading.unit == .mi
        if let now = reading.recentPace {
            let avg = reading.avgPace.map(timeText) ?? ""
            RunFigureLine(
                timeText(now), unit: reading.paceUnitText,
                label: avg.isEmpty
                    ? Text(mile ? "Mile time now" : "Km time now")
                    : Text(mile ? "Mile time now · avg \(avg)" : "Km time now · avg \(avg)"),
                paused: reading.paused)
        } else if let avg = reading.avgPace {
            RunFigureLine(
                timeText(avg), unit: reading.paceUnitText, label: Text(mile ? "Avg mile time" : "Avg km time"),
                paused: reading.paused)
        }
    }

    @ViewBuilder private var heartLine: some View {
        if let bpm = reading.bpm {
            RunFigureLine("\(bpm)", unit: "bpm", label: Text("Heart rate"), color: Palette.dataHRV, paused: false) {
                if let zone = reading.zone { HeartZoneBar(zone: zone) }
            }
        }
    }
}

/// One live figure: the number, its unit lighter beside it, the label under it.
struct RunFigureLine<Trailing: View>: View {
    let value: String
    let unit: String?
    let label: Text
    let color: Color
    let lead: Bool
    let paused: Bool
    let trailing: Trailing

    init(
        _ value: String, unit: String? = nil, label: Text, color: Color = Palette.ink, lead: Bool = false,
        paused: Bool, @ViewBuilder trailing: () -> Trailing = { EmptyView() }
    ) {
        self.value = value
        self.unit = unit
        self.label = label
        self.color = color
        self.lead = lead
        self.paused = paused
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Text(verbatim: value).runFigure(lead: lead)
                        .foregroundStyle(paused ? Palette.ink2 : color)
                        .contentTransition(.numericText())
                    if let unit {
                        Text(verbatim: unit).font(.topsetTitle3).foregroundStyle(Palette.ink2)
                    }
                }
                label.font(.topsetBody).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            trailing.padding(.bottom, Space.s1)
        }
        .padding(.vertical, Space.s2)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.separator).frame(height: 0.5) }
        .accessibilityElement(children: .combine)
    }
}

/// Five segments filled up to the zone, with the zone in words: never colour alone.
struct HeartZoneBar: View {
    let zone: Int

    var body: some View {
        VStack(alignment: .trailing, spacing: Space.s1) {
            HStack(spacing: 3) {
                ForEach(1...5, id: \.self) { index in
                    Capsule().fill(Palette.dataHRV.opacity(index <= zone ? 1 : 0.25)).frame(width: 17, height: 6)
                }
            }
            .accessibilityHidden(true)
            Text("Zone \(zone)").font(.topsetCallout).foregroundStyle(Palette.dataHRV)
        }
    }
}

/// The second page: each whole mile (or km) with its time and heart rate, and
/// the one you're on filling.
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
                                        .foregroundStyle(Palette.ink2).monospacedDigit()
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

    private func current(mile: Bool) -> some View {
        let done = String(format: "%.2f", reading.splitProgress)
        return VStack(alignment: .leading, spacing: Space.s2) {
            HStack {
                Text(mile ? "Mile \(reading.wholeSplits + 1)" : "Km \(reading.wholeSplits + 1)")
                    .font(.topsetHeadline)
                Spacer()
                Text(verbatim: "\(done) of 1 \(reading.unitText)").foregroundStyle(Palette.ink2).monospacedDigit()
            }
            Capsule().fill(Palette.track).frame(height: 6)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule().fill(Palette.accent).frame(width: proxy.size.width * reading.splitProgress)
                    }
                }
        }
        .padding(.top, Space.s3)
        .accessibilityElement(children: .combine)
    }
}
