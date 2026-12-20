import DesignSystem
import SwiftUI
import Training

/// A run or walk in progress: the distance big, then time, mile (or km) time,
/// heart rate while something measures it, and the last whole mile. On a
/// treadmill the time is the big number and the distance is typed at the end.
/// Pause stops the clock; End shows only while paused, so a pocket can't end
/// the run with one touch.
public struct LiveRunScreen: View {
    let track: RunTrack
    let walking: Bool
    let treadmill: Bool
    let locationDenied: Bool
    let onPause: () -> Void
    let onResume: () -> Void
    /// The typed distance in metres (a treadmill, or outside with no GPS distance), or nil.
    let onEnd: (Double?) -> Void
    /// End without keeping the run.
    let onDiscard: () -> Void

    @State private var typingDistance = false
    @State private var distanceText = ""
    private let unit = RunUnit(.current)
    private let scale = DistanceUnit.long

    public init(
        track: RunTrack, walking: Bool, treadmill: Bool, locationDenied: Bool, onPause: @escaping () -> Void,
        onResume: @escaping () -> Void, onEnd: @escaping (Double?) -> Void, onDiscard: @escaping () -> Void
    ) {
        self.track = track
        self.walking = walking
        self.treadmill = treadmill
        self.locationDenied = locationDenied
        self.onPause = onPause
        self.onResume = onResume
        self.onEnd = onEnd
        self.onDiscard = onDiscard
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let seconds = track.seconds(at: context.date)
            VStack(spacing: Space.s6) {
                header
                if treadmill {
                    hero(timeText(seconds), label: "time")
                } else {
                    hero(String(format: "%.2f", scale.value(ofMetres: track.metres)), label: distanceWord)
                }
                figures(seconds: seconds, at: context.date)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Space.s4)
            .padding(.top, Space.s4)
        }
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) { dock }
        .alert(treadmill ? "Treadmill distance" : "How far did you go?", isPresented: $typingDistance) {
            TextField("Distance", text: $distanceText).keyboardType(.decimalPad)
            Button("Save") { onEnd(typedMetres) }.disabled(typedMetres == nil)
            Button("Discard", role: .destructive, action: onDiscard)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(distanceMessage)
        }
    }

    private var header: some View {
        HStack {
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink2)
            Spacer()
            if track.isPaused {
                Text("Paused").font(.topsetHeadline).foregroundStyle(Palette.ink2)
            } else if !treadmill {
                Label(locationDenied ? "Location off" : "GPS", systemImage: "location")
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
    }

    private func hero(_ value: String, label: LocalizedStringKey) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: value).numberStyle(.hero).foregroundStyle(Palette.ink)
                .contentTransition(.numericText())
            Text(label).font(.topsetCallout).foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func figures(seconds: Double, at date: Date) -> some View {
        Grid(alignment: .leading, horizontalSpacing: Space.s4, verticalSpacing: Space.s4) {
            GridRow {
                if treadmill {
                    StatFigure("Heart rate", value: bpmText(at: date))
                } else {
                    StatFigure("Time", value: timeText(seconds))
                    StatFigure(unit == .mi ? "Mile time" : "Km time", value: paceText(seconds))
                }
            }
            if !treadmill {
                GridRow {
                    StatFigure("Heart rate", value: bpmText(at: date))
                    StatFigure(unit == .mi ? "Last mile" : "Last km", value: lastSplitText)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var dock: some View {
        HStack(spacing: Space.s2) {
            if track.isPaused {
                SecondaryButton("End", systemImage: "stop.fill") {
                    if needsDistance { typingDistance = true } else { onEnd(nil) }
                }
                PrimaryButton("Resume", systemImage: "play.fill", action: onResume)
            } else {
                PrimaryButton("Pause", systemImage: "pause.fill", action: onPause)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    private var title: String {
        switch (walking, treadmill) {
        case (false, false): String(localized: "Outdoor run")
        case (false, true): String(localized: "Treadmill run")
        case (true, false): String(localized: "Outdoor walk")
        case (true, true): String(localized: "Treadmill walk")
        }
    }

    /// A treadmill, or GPS measured too little to keep: the distance is typed.
    private var needsDistance: Bool { treadmill || track.metres < 10 }

    private var distanceMessage: LocalizedStringKey {
        switch (treadmill, unit) {
        case (true, .mi): "In miles, from the treadmill's display."
        case (true, .km): "In km, from the treadmill's display."
        case (false, .mi): "GPS measured no distance. Type it in miles to keep the run."
        case (false, .km): "GPS measured no distance. Type it in km to keep the run."
        }
    }

    private var distanceWord: LocalizedStringKey { unit == .mi ? "miles" : "kilometres" }

    private func paceText(_ seconds: Double) -> String {
        guard track.metres >= 50, let pace = RunRecords.pace(metres: track.metres, seconds: seconds, unit: unit) else {
            return "–:––"
        }
        return timeText(pace)
    }

    private var lastSplitText: String {
        track.lastSplitSeconds.map(timeText) ?? "–:––"
    }

    private func bpmText(at date: Date) -> String {
        track.currentBpm(at: date).map { "\($0) bpm" } ?? "–"
    }

    private var typedMetres: Double? {
        let typed = Double(distanceText.replacingOccurrences(of: ",", with: "."))
        return typed.flatMap { $0 > 0 && $0 < 1000 ? scale.metres(fromValue: $0) : nil }
    }
}
