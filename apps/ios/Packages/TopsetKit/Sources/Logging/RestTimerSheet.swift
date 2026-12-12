import DesignSystem
import Foundation
import Store
import SwiftUI

/// The whole rest timer, from a tap on the rest bar: a ring you can read
/// from the floor, presets for this rest, ±15 s, Skip, and the set it leads
/// to. Swipe down to go back; the bar keeps counting.
struct RestTimerSheet: View {
    let workout: Workout
    /// "Back Squat".
    let exercise: String?
    /// "Back Squat · set 2 · 240 × 4".
    let upNext: String?
    let onAdjust: (Int) -> Void
    let onSkip: () -> Void

    @Environment(\.dismiss) private var dismiss

    static let presets = [60, 90, 120, 150, 180, 240]

    var body: some View {
        VStack(spacing: Space.s5) {
            HStack {
                Text(exercise.map { "Rest · \($0)" } ?? String(localized: "Rest"))
                    .font(.topsetLabel).textCase(.uppercase).tracking(0.8)
                    .foregroundStyle(Palette.ink3)
                Spacer()
            }
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                ring(remaining: workout.restEndsAt.map { $0.timeIntervalSince(context.date) } ?? 0)
            }
            presetRow
            HStack(spacing: Space.s2) {
                control(Text(verbatim: "−15")) { onAdjust(-15) }.accessibilityLabel("Rest 15 seconds less")
                control(Text(verbatim: "+15")) { onAdjust(15) }.accessibilityLabel("Rest 15 seconds more")
                control(Text("Skip rest"), prominent: true) {
                    onSkip()
                    dismiss()
                }
                .layoutPriority(1)
            }
            if let upNext {
                HStack(spacing: Space.s3) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Next").font(.topsetMicro).textCase(.uppercase).tracking(0.6)
                            .foregroundStyle(Palette.ink3)
                        Text(verbatim: upNext).font(.topsetCallout.weight(.semibold)).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    }
                    Spacer(minLength: 0)
                }
                .padding(Space.s3)
                .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s6)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.surface2)
        .onChange(of: workout.restEndsAt) { _, ends in
            if ends == nil { dismiss() }
        }
    }

    private func ring(remaining: TimeInterval) -> some View {
        let total = workout.restTotalSeconds
        let seconds = max(0, Int(remaining.rounded(.up)))
        let fraction = total > 0 ? min(1, max(0, remaining / Double(total))) : 0
        return ZStack {
            Circle().stroke(Palette.fillControl, lineWidth: 10)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(Palette.accentText, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text(verbatim: RestDock.clock(seconds))
                    .numberStyle(.hero)
                    .fontWeight(.semibold)
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(Palette.ink)
                Text("of \(RestDock.clock(total))")
                    .font(.topsetFootnote).monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
        }
        .frame(width: 236, height: 236)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rest, \(seconds) seconds left of \(total)")
    }

    private var presetRow: some View {
        HStack(spacing: Space.s1) {
            ForEach(Self.presets, id: \.self) { preset in
                let on = preset == workout.restTotalSeconds
                Button {
                    onAdjust(preset - workout.restTotalSeconds)
                } label: {
                    Text(verbatim: RestDock.clock(preset))
                        .font(.system(.subheadline, weight: .semibold)).monospacedDigit()
                        .foregroundStyle(on ? Palette.bg : Palette.ink)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                        .background(on ? Palette.ink : Palette.fillControl, in: .capsule)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Rest \(preset) seconds")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private func control(_ label: Text, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label
                .font(.system(.body, weight: .semibold)).monospacedDigit()
                .foregroundStyle(prominent ? Palette.onAccent : Palette.ink)
                .frame(maxWidth: .infinity, minHeight: HitTarget.gym)
                .background(prominent ? Palette.accent : Palette.fillControl, in: .capsule)
        }
        .buttonStyle(.plain)
    }
}
