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
    /// Inline beside a shrunken tab bar, it keeps the clock, and the line of detail only when all of it fits.
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    public init(workout: Workout, athlete: Athlete?, onOpen: @escaping () -> Void) {
        self.workout = workout
        self.athlete = athlete
        self.onOpen = onOpen
    }

    public var body: some View {
        // Worked out when the workout changes, not on every tick of the clock.
        let next = nextFigure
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
                            detail(next.map { String(localized: "Rest, then \($0)") } ?? String(localized: "Rest"))
                        } else {
                            Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(Palette.accentText)
                            Text(verbatim: Self.elapsed(Int(now.timeIntervalSince(workout.startedAt))))
                                .font(.system(.headline, weight: .semibold)).monospacedDigit()
                            detail(next.map { String(localized: "Next · \($0)") } ?? workout.name)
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

    /// "42:10", then "1:02:10", the way the workout's own clock counts.
    static func elapsed(_ seconds: Int) -> String {
        let seconds = max(0, seconds)
        guard seconds >= 3600 else { return RestDock.clock(seconds) }
        let past = RestDock.clock(seconds % 3600)
        return "\(seconds / 3600):\(past.count < 5 ? "0" : "")\(past)"
    }

    /// "Back Squat · 240 × 4", or nil once every set is logged.
    private var nextFigure: String? {
        WorkoutProgress(workout).current.map { "\($0.exercise?.name ?? "") · \(WorkoutProgress.figure(of: $0))" }
    }

    private func detail(_ text: String) -> some View { AccessoryDetail(text, inline: placement == .inline) }

    private func skip() {
        WorkoutLog(context: context).endRest(of: workout)
        RestAlert.cancel()
        WorkoutActivity.sync(workout, enabled: athlete?.preferences?.liveActivity ?? true)
    }
}
