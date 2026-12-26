import DesignSystem
import SwiftUI

/// The day a friend last did the lift and its sets, or only the day
/// while they keep weights private.
struct FriendLastTime: View {
    let last: FriendLift.Workout

    var body: some View {
        Card {
            SideBySide(alignment: .firstTextBaseline) {
                Text(verbatim: last.sets == nil ? String(localized: "Last time") : NextTimeCard.label(last.date))
                    .font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
            } trailing: {
                if let sets = last.sets {
                    SetLineView(line: sets, style: .callout, stacked: true)
                } else {
                    Text(last.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                        .font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// Every workout of the last 6 months from a friend who keeps weights private,
/// newest first, each with how far they had come. With weights the list is `SessionsScreen`, as the lifter's own is.
struct FriendLiftWorkouts: View {
    let exerciseID: String
    let title: String
    let workouts: [FriendLift.Workout]
    /// "Strength up 4% since Nov 2".
    let progress: String?

    var body: some View {
        ScrollView {
            SceneCard(
                exerciseID, title: Text("^[\(workouts.count) workout](inflect: true)"),
                detail: progress.map { Text(verbatim: $0) }, size: .strip
            )
            .padding(.bottom, Space.s2)
            LazyVStack(spacing: 0) {
                ForEach(workouts) { workout in
                    if workout.id != workouts.first?.id {
                        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
                    }
                    row(workout)
                }
            }
            .cardSurface()
            .padding(.bottom, Space.s6)
        }
        .contentMargins(.horizontal, Space.s4, for: .scrollContent)
        .background(Palette.bg)
        .navigationTitle(Text(verbatim: title))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ workout: FriendLift.Workout) -> some View {
        SideBySide(alignment: .firstTextBaseline) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                Text(workout.date, format: .dateTime.month(.abbreviated).day())
                    .font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                Text(workout.date, format: .dateTime.weekday(.abbreviated))
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        } trailing: {
            if let gain = workout.gain {
                Text(verbatim: gain).font(.topsetCallout.weight(.semibold)).monospacedDigit()
                    .foregroundStyle(Palette.ink)
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }
}
