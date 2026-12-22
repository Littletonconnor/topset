import DesignSystem
import Foundation
import Store
import SwiftUI

/// The whole rest timer, from a tap on the rest bar: a ring you can read
/// from the floor, −15, Skip rest and +15 together under the thumb, the
/// rest's length as one segmented row, and the set it leads to. An inset
/// sheet, so the workout stays in view behind it; swipe down or Close to go
/// back, and the bar keeps counting.
struct RestTimerSheet: View {
    let workout: Workout
    /// "Back Squat".
    let exercise: String?
    /// "Back Squat" and "Set 2 · 240 × 4 @ 8".
    let upNext: UpNext?
    /// "Each side of a 45 lb bar: 45 + 25", when the next set is on a barbell.
    var plates: String?
    let onAdjust: (Int) -> Void
    /// A preset: the rest starts over at that length, from now.
    let onPreset: (Int) -> Void
    let onSkip: () -> Void

    @Environment(\.dismiss) private var dismiss

    static let presets = [60, 90, 120, 150, 180, 240]
    static let ringSize: CGFloat = 212

    var body: some View {
        VStack(spacing: Space.s4) {
            header
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                ring(remaining: workout.restEndsAt.map { $0.timeIntervalSince(context.date) } ?? 0)
            }
            .padding(.vertical, Space.s2)
            controls
            presetPicker
            if let upNext {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Next")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .padding(.leading, Space.s1)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: upNext.set)
                            .font(.system(.body, weight: .semibold)).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                        Text(verbatim: upNext.lift)
                            .font(.system(.subheadline))
                            .foregroundStyle(Palette.ink2)
                        if let plates {
                            Text(verbatim: plates)
                                .font(.system(.subheadline)).monospacedDigit()
                                .foregroundStyle(Palette.ink2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s3)
                    .background(Palette.fillControl, in: .rect(cornerRadius: Radius.md))
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s4)
        .padding(.bottom, Space.s5)
        .presentationDetents(Self.detents)
        .presentationDragIndicator(.visible)
        .onChange(of: workout.restEndsAt) { _, ends in
            if ends == nil { dismiss() }
        }
    }

    /// Tall enough for everything at the default text size; larger text
    /// sizes open it full height.
    static let detents: Set<PresentationDetent> = [.height(640), .large]

    private var header: some View {
        HStack(alignment: .center, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Rest").font(.topsetTitle3)
                if let exercise {
                    Text(verbatim: exercise)
                        .font(.system(.subheadline))
                        .foregroundStyle(Palette.ink2)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(.body, weight: .semibold))
                    .frame(width: HitTarget.min, height: HitTarget.min)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Close")
        }
    }

    private func ring(remaining: TimeInterval) -> some View {
        let total = workout.restTotalSeconds
        let seconds = RestDock.seconds(remaining)
        return ZStack {
            RestRing(fraction: RestDock.fraction(remaining, of: total), lineWidth: 12)
            VStack(spacing: 2) {
                Text(verbatim: RestDock.clock(seconds))
                    .numberStyle(.hero)
                    .fontWeight(.semibold)
                    .contentTransition(.numericText(countsDown: true))
                    .foregroundStyle(Palette.ink)
                Text("of \(RestDock.clock(total))")
                    .font(.system(.subheadline)).monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
        }
        .frame(width: Self.ringSize, height: Self.ringSize)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rest, \(seconds) seconds left of \(total)")
    }

    /// −15, Skip rest, +15: one row, Skip in the middle where the thumb lands.
    private var controls: some View {
        HStack(spacing: Space.s3) {
            nudge(-15).accessibilityLabel("Rest 15 seconds less")
            Button {
                onSkip()
                dismiss()
            } label: {
                Text("Skip rest")
                    .font(.system(.body, weight: .semibold))
                    .foregroundStyle(Palette.onAccent)
                    .frame(maxWidth: .infinity, minHeight: HitTarget.primary)
                    .background(Palette.accent, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            nudge(15).accessibilityLabel("Rest 15 seconds more")
        }
    }

    private func nudge(_ seconds: Int) -> some View {
        Button {
            onAdjust(seconds)
        } label: {
            Text(verbatim: seconds < 0 ? "−\(-seconds)" : "+\(seconds)")
                .font(.system(.body, weight: .semibold)).monospacedDigit()
                .foregroundStyle(Palette.ink)
                .frame(width: HitTarget.primary, height: HitTarget.primary)
                .background(Palette.fillControl, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
    }

    /// The rest's length as iOS's own segmented control, the current one
    /// picked. A tap sets the time left to that preset, from now. A length
    /// off the list (after ±15) leaves none picked.
    private var presetPicker: some View {
        Picker(
            "Rest for",
            selection: Binding(
                get: { workout.restTotalSeconds },
                set: { preset in onPreset(preset) }
            )
        ) {
            ForEach(Self.presets, id: \.self) { preset in
                Text(verbatim: RestDock.clock(preset)).monospacedDigit()
                    .accessibilityLabel(Text("\(preset) seconds"))
                    .tag(preset)
            }
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
    }
}
