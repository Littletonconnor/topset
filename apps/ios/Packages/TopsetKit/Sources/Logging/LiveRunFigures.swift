import DesignSystem
import SwiftUI
import Training

/// The numbers under the picture, read at a glance mid-stride and always in
/// the same place: the time largest, then what the activity measures, then the
/// heart rate once something sends one.
struct LiveRunFigures: View {
    let reading: LiveRunReading
    let activity: CardioActivity

    var body: some View {
        let figures = reading.figures(for: activity)
        VStack(alignment: .leading, spacing: Space.s3) {
            Text(timeText(reading.seconds)).runFigure(lead: true)
                .foregroundStyle(reading.paused ? Palette.ink2 : Palette.ink)
                .contentTransition(.numericText())
                .accessibilityLabel("Time")
                .accessibilityValue(timeText(reading.seconds))
            if !figures.isEmpty { LiveFigureGrid(figures: figures, paused: reading.paused) }
            if reading.heart != nil {
                if !figures.isEmpty { Rectangle().fill(Palette.separator).frame(height: 0.5) }
                LiveHeartLine(reading: reading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s3)
        .padding(.bottom, Space.s4)
    }
}

/// One number of a live run with what it is.
struct LiveFigure: Identifiable {
    enum Kind { case distance, pace, speed, steps }

    let id: Kind
    let label: LocalizedStringKey
    let value: String
    var unit: String?
}

extension LiveRunReading {
    /// What this activity measures, most important first. A class or a machine is timed and has none, a ride has
    /// no mile time, and steps are for walks and treadmills. Mile time is the one now; speed is the average.
    func figures(for activity: CardioActivity) -> [LiveFigure] {
        guard activity.measure != .time else { return [] }
        var figures = [LiveFigure(id: .distance, label: "Distance", value: distanceText, unit: unitText)]
        if activity.isOnFoot {
            // "–:––" until there is ground enough to say, so the others keep their place.
            figures.append(
                LiveFigure(
                    id: .pace, label: unit == .mi ? "Mile time" : "Km time",
                    value: (recentPace ?? avgPace).map(timeText) ?? "–:––"))
        }
        figures.append(LiveFigure(id: .speed, label: "Avg speed", value: speedText(avgSpeed), unit: speedUnitText))
        if activity.isWalk || activity.isTreadmill, let steps {
            figures.append(LiveFigure(id: .steps, label: "Steps", value: steps.formatted()))
        }
        return figures
    }
}

/// Three figures across, or two and two, so no row is left with a gap; one
/// under the other at the accessibility text sizes.
private struct LiveFigureGrid: View {
    let figures: [LiveFigure]
    let paused: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    private var columns: Int { typeSize.isAccessibilitySize ? 1 : figures.count == 3 ? 3 : 2 }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            ForEach(Array(stride(from: 0, to: figures.count, by: columns)), id: \.self) { start in
                HStack(alignment: .top, spacing: Space.s3) {
                    ForEach(figures[start..<min(start + columns, figures.count)]) { figure($0) }
                }
            }
        }
    }

    private func figure(_ figure: LiveFigure) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(figure.label).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: figure.value).numberStyle(columns == 3 ? .md : .lg)
                    .foregroundStyle(paused ? Palette.ink2 : Palette.ink)
                    .contentTransition(.numericText())
                if let unit = figure.unit {
                    Text(verbatim: unit).font(.topsetCallout).foregroundStyle(Palette.ink2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The beat now with its zone, and under it the trace beating at that
/// rate. Left out until something sends a heart rate.
struct LiveHeartLine: View {
    let reading: LiveRunReading

    var body: some View {
        if let heart = reading.heart {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .bottom) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                        Text(verbatim: "\(heart.bpm)").numberStyle(.lg).foregroundStyle(Palette.dataHRV)
                            .contentTransition(.numericText())
                        Text(verbatim: "bpm").font(.topsetCallout).foregroundStyle(Palette.ink2)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    Spacer(minLength: Space.s2)
                    if let zone = reading.zone {
                        HeartZoneBar(zone: zone).padding(.bottom, Space.s1)
                    } else if heart.age > 15 {
                        // A watch saves one every few minutes: say how old it is.
                        Text("\(max(1, Int(heart.age / 60))) min ago").font(.topsetCallout)
                            .foregroundStyle(Palette.ink2).padding(.bottom, Space.s1)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Heart rate")
                .accessibilityValue(spoken(heart))
                HeartMonitor(bpm: heart.bpm, live: heart.age <= 15)
            }
        }
    }

    private func spoken(_ heart: (bpm: Int, age: Double)) -> Text {
        if let zone = reading.zone { return Text("\(heart.bpm) bpm, zone \(zone)") }
        guard heart.age > 15 else { return Text("\(heart.bpm) bpm") }
        return Text("\(heart.bpm) bpm, \(max(1, Int(heart.age / 60))) min ago")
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
            Text("Zone \(zone)").font(.topsetCallout).foregroundStyle(Palette.ink)
        }
    }
}
