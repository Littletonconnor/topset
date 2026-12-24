import DesignSystem
import SwiftUI
import Training

/// The first page, read at a glance mid-stride, most important first: time
/// largest, then distance, then mile time and speed side by side, then heart
/// rate, then steps on walks and treadmills. A ride leaves out the mile time.
/// Each figure is a number with its unit and at most two words under
/// it, one VoiceOver element each, the same for runs and walks. Mile time is
/// the one now (the average waits for the summary); speed is the average. A
/// figure with nothing to show yet (no pace, no heart rate) is left out.
struct LiveRunFigures<Header: View>: View {
    let reading: LiveRunReading
    let activity: CardioActivity
    /// Takes the treadmill's own distance; nil outdoors.
    let onDistance: ((Double) -> Void)?
    let header: Header

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header.padding(.bottom, Space.s2)
                LiftScene(activity.exerciseID, light: TrailLight(at: .now), across: 0.5)
                    .frame(height: 104)
                    .clipShape(.rect(cornerRadius: Radius.xl))
                    .padding(.bottom, Space.s2)
                RunFigureLine(
                    timeText(reading.seconds), label: nil, spoken: Text("Time"), lead: true, paused: reading.paused)
                RunFigureLine(
                    reading.distanceText, unit: reading.unitText, label: nil, spoken: Text("Distance"),
                    paused: reading.paused
                )
                .overlay(alignment: .trailing) {
                    if let onDistance {
                        DistanceFix(activity: activity, metres: max(reading.metres, 1), onFix: onDistance)
                    }
                }
                HStack(alignment: .bottom, spacing: Space.s4) {
                    if activity.isOnFoot { paceFigure }
                    RunFigureLine(
                        reading.speedText(reading.avgSpeed), unit: reading.speedUnitText, label: Text("Avg speed"),
                        paused: reading.paused)
                }
                LiveHeartLine(reading: reading)
                // Outdoor runs leave steps out.
                if activity.isWalk || activity.isTreadmill {
                    RunFigureLine(
                        reading.steps.formatted(), label: Text("Steps"), paused: reading.paused)
                }
            }
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s4)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// Mile time now, or "–:––" until there is ground enough to say, so speed keeps its place.
    private var paceFigure: some View {
        RunFigureLine(
            (reading.recentPace ?? reading.avgPace).map(timeText) ?? "–:––", unit: reading.paceUnitText,
            label: reading.unit == .mi ? Text("Mile time") : Text("Km time"), paused: reading.paused)
    }

}

/// The beat now with its zone, and under it the trace beating at that
/// rate. Left out until something sends a heart rate.
struct LiveHeartLine: View {
    let reading: LiveRunReading

    var body: some View {
        if let heart = reading.heart {
            VStack(spacing: 0) {
                RunFigureLine(
                    "\(heart.bpm)", unit: "bpm", label: heartLabel(age: heart.age), color: Palette.dataHRV,
                    paused: false, rule: false
                ) {
                    if let zone = reading.zone { HeartZoneBar(zone: zone) }
                }
                HeartMonitor(bpm: heart.bpm, live: heart.age <= 15)
                    .padding(.bottom, Space.s2)
                    .overlay(alignment: .bottom) { Rectangle().fill(Palette.separator).frame(height: 0.5) }
            }
        }
    }

    private func heartLabel(age: Double) -> Text {
        guard age > 15 else { return Text("Heart rate") }
        return Text("Heart rate · \(max(1, Int(age / 60))) min ago")
    }
}

/// One live figure: the number, its unit lighter beside it, a short label under it.
struct RunFigureLine<Trailing: View>: View {
    let value: String
    let unit: String?
    let label: Text?
    /// What VoiceOver names a figure that shows no label.
    let spoken: Text?
    let color: Color
    let lead: Bool
    let paused: Bool
    /// The hairline under it; off where something sits below in the same line.
    let rule: Bool
    let trailing: Trailing

    init(
        _ value: String, unit: String? = nil, label: Text?, spoken: Text? = nil, color: Color = Palette.ink,
        lead: Bool = false, paused: Bool, rule: Bool = true, @ViewBuilder trailing: () -> Trailing = { EmptyView() }
    ) {
        self.value = value
        self.unit = unit
        self.label = label
        self.spoken = spoken
        self.color = color
        self.lead = lead
        self.paused = paused
        self.rule = rule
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
                if let label { label.font(.topsetFootnote).foregroundStyle(Palette.ink2) }
            }
            Spacer(minLength: Space.s2)
            trailing.padding(.bottom, Space.s1)
        }
        .padding(.vertical, Space.s2)
        .overlay(alignment: .bottom) {
            if rule { Rectangle().fill(Palette.separator).frame(height: 0.5) }
        }
        .accessibilityElement(children: .combine)
        .modifier(SpokenName(name: label == nil ? spoken : nil, value: spokenValue))
    }

    private var spokenValue: String {
        [value, unit].compactMap(\.self).joined(separator: " ")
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

/// Names a figure for VoiceOver when it shows no label of its own.
private struct SpokenName: ViewModifier {
    let name: Text?
    let value: String

    func body(content: Content) -> some View {
        if let name {
            content.accessibilityLabel(name).accessibilityValue(Text(verbatim: value))
        } else {
            content
        }
    }
}
