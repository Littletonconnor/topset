import DesignSystem
import SwiftUI
import Training

/// A run, class or other cardio in progress: the picture on top, and under it the figures, which stay
/// where they are while a swipe turns the picture to the week's trail with friends or, outdoors, the map.
/// The picture takes the room the figures leave, so a class with only a time has the largest. Pause stops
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
    /// The week's trail with friends, given the height the figures cover; nil without friends.
    let trail: ((CGFloat) -> AnyView)?

    @State private var ending = false
    @State private var page = LiveRunPage.lifter
    /// What is being typed off the treadmill's display.
    @State private var entry: TreadmillEntry?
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
        let light = TrailLight(at: .now)
        VStack(spacing: -LiveRunPicture.tuck) {
            LiveRunPicture(
                track: track, activity: activity, light: light, pages: pages, page: $page, trail: trail
            )
            .frame(minHeight: 180, maxHeight: .infinity)
            .overlay(alignment: .top) {
                everySecond { reading in
                    LiveRunHeader(
                        reading: reading, activity: activity, locationDenied: locationDenied, light: light,
                        hasTitle: page == .lifter, onEdit: treadmill.map { _ in { entry = $0 } },
                        onPutAway: onPutAway)
                }
                .padding(.horizontal, Space.s4)
            }
            figures
                // First to the room, so the picture gives way before a figure does.
                .layoutPriority(1)
        }
        .background { Palette.bg.ignoresSafeArea() }
        .safeAreaBar(edge: .bottom) {
            buttons.padding(.horizontal, Space.s4).padding(.bottom, Space.s2)
        }
        .cue(.lightTap, trigger: track.wholeSplits)
        .treadmillTyping($entry, track: track, unit: unit, edits: treadmill)
        .confirmationDialog(endTitle, isPresented: $ending, titleVisibility: .visible) {
            if measured { Button("Save", action: onEnd) }
            Button("Discard", role: .destructive, action: onDiscard)
        } message: {
            if !measured { Text(tooShort) }
        }
    }

    /// On a panel that comes up over the picture; where the text is too large for all of them, they scroll.
    private var figures: some View {
        everySecond { reading in
            let figures = LiveRunFigures(reading: reading, activity: activity)
            ViewThatFits(in: .vertical) {
                figures
                ScrollView { figures }
            }
        }
        .background {
            UnevenRoundedRectangle(topLeadingRadius: LiveRunPicture.tuck, topTrailingRadius: LiveRunPicture.tuck)
                .fill(Palette.bg)
                .ignoresSafeArea(edges: .horizontal)
        }
    }

    /// Only what changes with the clock is inside, so the picture isn't drawn again each second.
    private func everySecond(@ViewBuilder _ content: @escaping (LiveRunReading) -> some View) -> some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            content(LiveRunReading(track: track, at: context.date, unit: unit, zones: zones))
        }
    }

    /// The trail is walked and run, never ridden, and only outdoors is there a map.
    private var pages: [LiveRunPage] {
        [.lifter] + (trail != nil && activity.isOnFoot ? [.trail] : []) + (activity.measure == .gps ? [.map] : [])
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
