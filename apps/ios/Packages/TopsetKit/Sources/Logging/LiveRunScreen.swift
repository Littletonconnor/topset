import DesignSystem
import SwiftUI
import Training

/// A run, class or other cardio in progress: the figures, then a swipe away the week's trail
/// for a lifter with friends on foot, and outdoors a map of the route, like Apple's Workout app. On a
/// treadmill the distance comes from steps; a class or a machine is timed, with the picture filling the
/// page under the time and heart rate. Pause stops
/// the clock; End shows only while paused, so a pocket can't end the run with
/// one touch. The chevron puts it away to use the rest of the app.
public struct LiveRunScreen: View {
    let track: RunTrack
    let activity: CardioActivity
    let locationDenied: Bool
    let zones: HeartZones
    let onPause: () -> Void
    let onResume: () -> Void
    /// End and keep the run: distance, time and heart rate as tracked.
    let onEnd: () -> Void
    /// End without keeping the run.
    let onDiscard: () -> Void
    /// Takes what the treadmill's own display says, typed mid-run; nil outdoors.
    let treadmill: TreadmillEdits?
    /// Puts the run away, still tracking, to use the rest of the app; nil where it can't come back.
    let onPutAway: (() -> Void)?
    /// The week's trail with friends, given the height its panel covers; nil without friends.
    let trail: ((CGFloat) -> AnyView)?

    @State private var ending = false
    @State private var page = LiveRunPage.figures
    /// What is being typed off the treadmill's display.
    @State private var entry: TreadmillEntry?
    /// Where the trail's panel starts on the screen.
    @State private var panelTop: CGFloat = 600
    /// Where the map's bar starts on the screen.
    @State private var mapBarTop: CGFloat = 600
    private let unit = RunUnit(.current)

    public init(
        track: RunTrack, activity: CardioActivity, locationDenied: Bool, zones: HeartZones,
        onPause: @escaping () -> Void, onResume: @escaping () -> Void, onEnd: @escaping () -> Void,
        onDiscard: @escaping () -> Void, treadmill: TreadmillEdits? = nil, onPutAway: (() -> Void)? = nil,
        trail: ((CGFloat) -> AnyView)? = nil
    ) {
        self.track = track
        self.activity = activity
        self.locationDenied = locationDenied
        self.zones = zones
        self.onPause = onPause
        self.onResume = onResume
        self.onEnd = onEnd
        self.onDiscard = onDiscard
        self.treadmill = treadmill
        self.onPutAway = onPutAway
        self.trail = trail
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let reading = LiveRunReading(track: track, at: context.date, unit: unit, zones: zones)
            if timed {
                LiveTimedFigures(reading: reading, activity: activity, header: header(reading))
            } else {
                swiped(reading)
            }
        }
        .background { scenery.motion(.fade, value: page).ignoresSafeArea() }
        .safeAreaBar(edge: .bottom) { dock }
        .cue(.lightTap, trigger: track.wholeSplits)
        .treadmillTyping($entry, track: track, unit: unit, edits: treadmill)
        .confirmationDialog(endTitle, isPresented: $ending, titleVisibility: .visible) {
            if measured { Button("Save", action: onEnd) }
            Button("Discard", role: .destructive, action: onDiscard)
        } message: {
            if !measured { Text(tooShort) }
        }
    }

    /// The figures, and what a swipe away shows.
    private func swiped(_ reading: LiveRunReading) -> some View {
        TabView(selection: $page) {
            LiveRunFigures(
                reading: reading, activity: activity, onEdit: treadmill.map { _ in { entry = $0 } },
                header: header(reading)
            )
            .tag(LiveRunPage.figures)
            if hasTrail {
                LiveRunTrail(reading: reading, top: $panelTop).tag(LiveRunPage.trail)
            }
            if hasMap {
                LiveRunMapBar(reading: reading, top: $mapBarTop).tag(LiveRunPage.map)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }

    /// No distance to measure: a class, a machine or a swim.
    private var timed: Bool { activity.measure == .time }
    private var hasMap: Bool { activity.measure == .gps }
    /// The trail is walked and run, never ridden.
    private var hasTrail: Bool { trail != nil && activity.isOnFoot }

    /// What it is, and on the right only what needs a look: Paused, Weak GPS,
    /// Location off, or Set speed when a treadmill's phone feels no steps. The chevron before it puts the run away.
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
                Text(verbatim: activity.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer()
                if let status = status(reading) {
                    Text(status).font(.topsetHeadline).foregroundStyle(Palette.attention)
                }
            }
            .accessibilityElement(children: .combine)
            if treadmill != nil, reading.stepsQuiet {
                Button("Set speed") { entry = .speed }
                    .font(.topsetHeadline)
                    .frame(minHeight: HitTarget.min)
                    .contentShape(.rect)
            }
        }
    }

    private func status(_ reading: LiveRunReading) -> LocalizedStringKey? {
        if track.isPaused { return "Paused" }
        if timed || activity.isTreadmill { return nil }
        if locationDenied { return "Location off" }
        return reading.weakSignal ? "Weak GPS" : nil
    }

    private var pages: [LiveRunPage] {
        timed ? [.figures] : [.figures] + (hasTrail ? [.trail] : []) + (hasMap ? [.map] : [])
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
        HStack(spacing: Space.s2) {
            // Coloured as Apple's Workout app: Pause yellow, End red, Resume the one blue action.
            if track.isPaused {
                TintedButton("End", systemImage: "stop.fill", tint: Palette.alert, solid: true, role: .destructive) {
                    ending = true
                }
                PrimaryButton("Resume", systemImage: "play.fill", action: onResume)
            } else {
                TintedButton("Pause", systemImage: "pause.fill", tint: Palette.paused, solid: true, action: onPause)
            }
        }
    }

    /// Something to keep: a distance on foot, and time for everything else.
    private var measured: Bool { activity.isOnFoot ? track.metres >= 10 : track.seconds(at: .now) >= 10 }

    private var endTitle: LocalizedStringKey {
        guard activity.isOnFoot else { return "End now?" }
        return activity.isWalk ? "End this walk?" : "End this run?"
    }

    private var tooShort: LocalizedStringKey {
        activity.isOnFoot
            ? "Resume and keep going to have a distance to save." : "Resume and keep going to have a time to save."
    }
}

extension LiveRunScreen {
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
}

enum LiveRunPage: Hashable {
    case figures, trail, map
}
