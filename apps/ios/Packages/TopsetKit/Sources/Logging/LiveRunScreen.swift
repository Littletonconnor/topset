import DesignSystem
import SwiftUI
import Training

/// A run or walk in progress, in pages you swipe between like Apple's Workout
/// app: the figures (distance, mile time and speed now, heart rate with its
/// zone, time), the splits, and outdoors a map of the route. Runs and walks
/// look the same; on a treadmill the distance comes from steps. Pause stops
/// the clock; End shows only while paused, so a pocket can't end the run with
/// one touch. The chevron puts it away to use the rest of the app.
public struct LiveRunScreen: View {
    let track: RunTrack
    let walking: Bool
    let treadmill: Bool
    let locationDenied: Bool
    let zones: HeartZones
    let onPause: () -> Void
    let onResume: () -> Void
    /// The typed distance in metres (a treadmill, or outside with no GPS distance), or nil.
    let onEnd: (Double?) -> Void
    /// End without keeping the run.
    let onDiscard: () -> Void
    /// Puts the run away, still tracking, to use the rest of the app; nil where it can't come back.
    let onPutAway: (() -> Void)?

    @State private var typingDistance = false
    @State private var distanceText = ""
    @State private var page = LiveRunPage.figures
    private let unit = RunUnit(.current)
    private let scale = DistanceUnit.long

    public init(
        track: RunTrack, walking: Bool, treadmill: Bool, locationDenied: Bool, zones: HeartZones,
        onPause: @escaping () -> Void, onResume: @escaping () -> Void, onEnd: @escaping (Double?) -> Void,
        onDiscard: @escaping () -> Void, onPutAway: (() -> Void)? = nil
    ) {
        self.track = track
        self.walking = walking
        self.treadmill = treadmill
        self.locationDenied = locationDenied
        self.zones = zones
        self.onPause = onPause
        self.onResume = onResume
        self.onEnd = onEnd
        self.onDiscard = onDiscard
        self.onPutAway = onPutAway
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let reading = LiveRunReading(track: track, at: context.date, unit: unit, zones: zones)
            TabView(selection: $page) {
                LiveRunFigures(reading: reading, treadmill: treadmill, header: header(reading))
                    .tag(LiveRunPage.figures)
                LiveRunSplits(track: track, reading: reading, header: header(reading)).tag(LiveRunPage.splits)
                if !treadmill {
                    LiveRunMap(track: track, reading: reading).tag(LiveRunPage.map)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .interactive))
        }
        .background(Palette.bg)
        .safeAreaBar(edge: .bottom) { dock }
        .cue(.lightTap, trigger: track.wholeSplits)
        .alert("How far did you go?", isPresented: $typingDistance) {
            TextField("Distance", text: $distanceText).keyboardType(.decimalPad)
            Button("Save") { onEnd(typedMetres) }.disabled(typedMetres == nil)
            Button("Discard", role: .destructive, action: onDiscard)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(distanceMessage)
        }
    }

    /// What it is, and on the right only what needs a look: Paused, Weak GPS,
    /// Location off, No steps. The chevron before it puts the run away.
    private func header(_ reading: LiveRunReading) -> some View {
        HStack(spacing: Space.s2) {
            if let onPutAway {
                Button(action: onPutAway) {
                    Image(systemName: "chevron.down").font(.topsetHeadline).foregroundStyle(Palette.ink2)
                        .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Use the app while you go")
            }
            HStack {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer()
                if let status = status(reading) {
                    Text(status).font(.topsetHeadline).foregroundStyle(Palette.attention)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func status(_ reading: LiveRunReading) -> LocalizedStringKey? {
        if track.isPaused { return "Paused" }
        if treadmill { return reading.stepsQuiet ? "No steps" : nil }
        if locationDenied { return "Location off" }
        return reading.weakSignal ? "Weak GPS" : nil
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

    /// GPS or steps measured too little to keep: the distance is typed.
    private var needsDistance: Bool { track.metres < 10 }

    private var distanceMessage: LocalizedStringKey {
        switch (treadmill, unit) {
        case (true, .mi): "Steps measured no distance. Type the treadmill's, in miles, to keep the run."
        case (true, .km): "Steps measured no distance. Type the treadmill's, in km, to keep the run."
        case (false, .mi): "GPS measured no distance. Type it in miles to keep the run."
        case (false, .km): "GPS measured no distance. Type it in km to keep the run."
        }
    }

    private var typedMetres: Double? {
        let typed = Double(distanceText.replacingOccurrences(of: ",", with: "."))
        return typed.flatMap { $0 > 0 && $0 < 1000 ? scale.metres(fromValue: $0) : nil }
    }
}

enum LiveRunPage: Hashable {
    case figures, splits, map
}
