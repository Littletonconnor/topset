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

    public init(workout: Workout, athlete: Athlete?, onOpen: @escaping () -> Void) {
        self.workout = workout
        self.athlete = athlete
        self.onOpen = onOpen
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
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
                            detail(String(localized: "Rest"))
                        } else {
                            Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(Palette.accentText)
                            Text(verbatim: RestDock.clock(max(0, Int(now.timeIntervalSince(workout.startedAt)))))
                                .font(.system(.headline, weight: .semibold)).monospacedDigit()
                            detail(workout.name)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the workout")
                if let ends = workout.restEndsAt, ends > now {
                    Button("Skip", action: skip)
                        .font(.system(.callout, weight: .semibold))
                        .buttonStyle(.plain)
                        .foregroundStyle(Palette.ink)
                        .accessibilityLabel("Skip rest")
                }
            }
            .padding(.horizontal, Space.s4)
        }
    }

    /// "Next · Back Squat · 240 × 4", or the label alone once every set is logged.
    private func detail(_ label: String) -> some View {
        let next = WorkoutProgress(workout).current
        let text = next.map { "\($0.exercise?.name ?? "") · \(WorkoutProgress.figure(of: $0))" }
        return Text(verbatim: text.map { "\(String(localized: "Next")) · \($0)" } ?? label)
            .font(.topsetFootnote).monospacedDigit()
            .foregroundStyle(Palette.ink2)
            .lineLimit(1)
    }

    private func skip() {
        WorkoutLog(context: context).endRest(of: workout)
        RestNotification.cancel()
        WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
    }
}
