import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// The workout you closed to look at something else, riding above the tab
/// bar on every tab like a music player: the rest counting down with Skip,
/// or, between rests, how long the workout has run. Tap it to go back.
/// The Lock Screen and Dynamic Island keep the same rest through the Live
/// Activity.
public struct WorkoutAccessory: View {
    private let workout: Workout
    private let athlete: Athlete?
    private let onOpen: () -> Void

    @Environment(\.modelContext) private var context
    /// Inline beside a shrunken tab bar, it keeps the clock and drops the line of detail.
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    public init(workout: Workout, athlete: Athlete?, onOpen: @escaping () -> Void) {
        self.workout = workout
        self.athlete = athlete
        self.onOpen = onOpen
    }

    public var body: some View {
        // Worked out when the workout changes, not on every tick of the clock.
        let next = nextText
        return TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let now = timeline.date
            HStack(spacing: Space.s3) {
                Button(action: onOpen) {
                    HStack(spacing: Space.s3) {
                        if let ends = workout.restEndsAt, ends > now {
                            let seconds = Int(ends.timeIntervalSince(now).rounded(.up))
                            Image(systemName: "timer").foregroundStyle(Palette.accentText)
                            Text(verbatim: RestDock.clock(seconds))
                                .font(.system(.headline, weight: .semibold)).monospacedDigit()
                                .foregroundStyle(seconds <= RestDock.hotSeconds ? Palette.accentText : Palette.ink)
                            detail(next, or: String(localized: "Rest"))
                        } else {
                            Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(Palette.accentText)
                            Text(verbatim: RestDock.clock(max(0, Int(now.timeIntervalSince(workout.startedAt)))))
                                .font(.system(.headline, weight: .semibold)).monospacedDigit()
                            detail(next, or: workout.name)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the workout")
                if let ends = workout.restEndsAt, ends > now {
                    Button(action: skip) {
                        Text("Skip")
                            .font(.system(.callout, weight: .semibold))
                            .foregroundStyle(Palette.ink)
                            .frame(minWidth: HitTarget.min, minHeight: HitTarget.min)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Skip rest")
                }
            }
            .padding(.horizontal, Space.s4)
        }
    }

    /// "Next · Back Squat · 240 × 4", or nil once every set is logged.
    private var nextText: String? {
        WorkoutProgress(workout).current.map {
            "\(String(localized: "Next")) · \($0.exercise?.name ?? "") · \(WorkoutProgress.figure(of: $0))"
        }
    }

    @ViewBuilder
    private func detail(_ next: String?, or label: String) -> some View {
        if placement != .inline {
            Text(verbatim: next ?? label)
                .font(.topsetFootnote).monospacedDigit()
                .foregroundStyle(Palette.ink2)
                .lineLimit(1)
        }
    }

    private func skip() {
        WorkoutLog(context: context).endRest(of: workout)
        RestNotification.cancel()
        WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
    }
}
