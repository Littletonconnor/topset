import DesignSystem
import SwiftUI
import Training

/// A run or walk in progress: the figures, then a swipe away the week's trail
/// for a lifter with friends, and outdoors a map of the route, like Apple's Workout app. Runs and walks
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
    /// End and keep the run: distance, time and heart rate as tracked.
    let onEnd: () -> Void
    /// End without keeping the run.
    let onDiscard: () -> Void
    /// The distance on the treadmill's own display, typed mid-run; nil outdoors.
    let onDistance: ((Double) -> Void)?
    /// Puts the run away, still tracking, to use the rest of the app; nil where it can't come back.
    let onPutAway: (() -> Void)?
    /// The week's trail with friends, given the height its panel covers; nil without friends.
    let trail: ((CGFloat) -> AnyView)?

    @State private var ending = false
    @State private var page = LiveRunPage.figures
    /// Where the trail's panel starts on the screen.
    @State private var panelTop: CGFloat = 600
    /// Where the map's bar starts on the screen.
    @State private var mapBarTop: CGFloat = 600
    private let unit = RunUnit(.current)

    public init(
        track: RunTrack, walking: Bool, treadmill: Bool, locationDenied: Bool, zones: HeartZones,
        onPause: @escaping () -> Void, onResume: @escaping () -> Void, onEnd: @escaping () -> Void,
        onDiscard: @escaping () -> Void, onDistance: ((Double) -> Void)? = nil, onPutAway: (() -> Void)? = nil,
        trail: ((CGFloat) -> AnyView)? = nil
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
        self.onDistance = onDistance
        self.onPutAway = onPutAway
        self.trail = trail
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let reading = LiveRunReading(track: track, at: context.date, unit: unit, zones: zones)
            TabView(selection: $page) {
                LiveRunFigures(
                    reading: reading, showsSteps: walking || treadmill, walking: walking, treadmill: treadmill,
                    onDistance: onDistance,
                    header: header(reading)
                )
                .tag(LiveRunPage.figures)
                if trail != nil {
                    LiveRunTrail(reading: reading, top: $panelTop).tag(LiveRunPage.trail)
                }
                if !treadmill {
                    LiveRunMapBar(reading: reading, top: $mapBarTop).tag(LiveRunPage.map)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .background { scenery.motion(.fade, value: page).ignoresSafeArea() }
        .safeAreaBar(edge: .bottom) { dock }
        .cue(.lightTap, trigger: track.wholeSplits)
        .confirmationDialog(endTitle, isPresented: $ending, titleVisibility: .visible) {
            if measured { Button("Save", action: onEnd) }
            Button("Discard", role: .destructive, action: onDiscard)
        } message: {
            if !measured { Text("Resume and keep going to have a distance to save.") }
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

    /// What the page stands on, behind the status bar and the buttons too, so no picture ends in a line across the screen.
    private var scenery: some View {
        ZStack {
            Palette.bg
            switch page {
            case .figures: EmptyView()
            case .trail:
                if let trail {
                    GeometryReader { proxy in
                        trail(max(180, proxy.frame(in: .global).maxY - panelTop))
                    }
                    .clearStatusBar(on: TrailLight(at: .now))
                    .motionTransition(.fade)
                }
            case .map: LiveRunMap(track: track, barTop: mapBarTop).motionTransition(.fade)
            }
        }
    }

    private var pages: [LiveRunPage] {
        [.figures] + (trail == nil ? [] : [.trail]) + (treadmill ? [] : [.map])
    }

    private var dock: some View {
        VStack(spacing: Space.s3) {
            if pages.count > 1 {
                PageDots(count: pages.count, page: pages.firstIndex(of: page) ?? 0, onPicture: page == .trail) {
                    page = pages[$0]
                }
            }
            buttons
        }
        .padding(.horizontal, Space.s4)
        .padding(.bottom, Space.s2)
    }

    private var buttons: some View {
        let solid = page != .figures
        return HStack(spacing: Space.s2) {
            // Coloured as Apple's Workout app: Pause yellow, End red, Resume the one blue action.
            if track.isPaused {
                TintedButton("End", systemImage: "stop.fill", tint: Palette.alert, solid: solid, role: .destructive) {
                    ending = true
                }
                PrimaryButton("Resume", systemImage: "play.fill", action: onResume)
            } else {
                TintedButton("Pause", systemImage: "pause.fill", tint: Palette.paused, solid: solid, action: onPause)
            }
        }
    }

    private var title: String {
        switch (walking, treadmill) {
        case (false, false): String(localized: "Outdoor run")
        case (false, true): String(localized: "Treadmill run")
        case (true, false): String(localized: "Outdoor walk")
        case (true, true): String(localized: "Treadmill walk")
        }
    }

    /// Distance and time to keep: everything is tracked, nothing is typed.
    private var measured: Bool { track.metres >= 10 }

    private var endTitle: LocalizedStringKey { walking ? "End this walk?" : "End this run?" }
}

enum LiveRunPage: Hashable {
    case figures, trail, map
}
