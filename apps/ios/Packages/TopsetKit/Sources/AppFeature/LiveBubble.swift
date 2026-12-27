import DesignSystem
import Health
import Logging
import Store
import SwiftUI

/// The bar above the tabs, opened up: the workout and the cardio under way, a
/// row each with its own Skip or Pause. A tap on a row opens that one; a tap
/// anywhere else closes the bubble back into the bar.
struct LiveBubble: View {
    let workout: Workout
    let athlete: Athlete?
    let run: LiveRun
    /// Where the bar is on the screen.
    let bar: CGRect
    let onOpen: () -> Void
    let onOpenRun: () -> Void
    let onClose: () -> Void

    var body: some View {
        GeometryReader { screen in
            let place = BubblePlace(bar: bar, screen: screen.size)
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.25)
                    .contentShape(.rect)
                    .onTapGesture(perform: onClose)
                    .accessibilityHidden(true)
                    .motionTransition(.fade)
                rows
                    .frame(width: place.width)
                    .padding(.bottom, place.bottom)
                    .motionTransition(.pop(place.anchor))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .ignoresSafeArea()
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onClose)
    }

    private var rows: some View {
        VStack(spacing: 0) {
            WorkoutAccessory(workout: workout, athlete: athlete, style: .row, onOpen: onOpen)
                .padding(.vertical, Space.s4)
            Divider().overlay(Palette.separator).padding(.leading, Space.s4)
            if let tracker = run.tracker {
                RunAccessory(
                    track: tracker.track, activity: run.activity, style: .row, onOpen: onOpenRun,
                    onPause: { tracker.pause() }, onResume: { tracker.resume() }
                )
                .padding(.vertical, Space.s4)
            }
        }
        .cardSurface()
    }
}

/// Where the bubble sits: over the bar it grew out of, its foot on the bar's.
struct BubblePlace: Equatable {
    let width: CGFloat
    /// From the bottom of the screen.
    let bottom: CGFloat
    /// The middle of the bar, which sits to one side beside a shrunken tab bar.
    let anchor: UnitPoint

    /// Over the tab bar, for a bar that hasn't said where it is.
    static let usualBottom: CGFloat = 88

    init(bar: CGRect, screen: CGSize) {
        width = min(screen.width - 2 * Space.s5, 440)
        let isKnown = bar.height > 0 && bar.maxY <= screen.height && bar.minY > screen.height / 2
        bottom = isKnown ? screen.height - bar.maxY : Self.usualBottom
        let left = (screen.width - width) / 2
        anchor = UnitPoint(x: isKnown ? min(max((bar.midX - left) / width, 0), 1) : 0.5, y: 1)
    }
}
