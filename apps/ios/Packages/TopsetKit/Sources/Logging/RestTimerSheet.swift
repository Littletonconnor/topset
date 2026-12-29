import DesignSystem
import Foundation
import Store
import SwiftUI

/// The big rest timer, from a tap on the rest bar: a ring you can read from
/// the floor, and −15 s, Skip and +15 s under the thumb. Nothing else: the
/// next set and its plates are on the page behind it. The length inside the
/// ring opens iOS's own menu of lengths. Solid, so the workout never shows
/// through, and only as tall as it needs; swipe it down and the bar keeps
/// counting.
struct RestTimerSheet: View {
    let workout: Workout
    let keeps: RestKeeps
    let onAdjust: (Int) -> Void
    /// A preset: the rest starts over at that length, from now.
    let onPreset: (Int) -> Void
    let onSkip: () -> Void

    /// A first guess at the height, before it is measured.
    @State private var height: CGFloat = 390
    @Environment(\.dismiss) private var dismiss

    static let presets = [60, 90, 120, 150, 180, 240]
    static let ringSize: CGFloat = 240

    var body: some View {
        VStack(spacing: Space.s6) {
            ZStack {
                TimelineView(.periodic(from: .now, by: 0.25)) { context in
                    ring(remaining: workout.restEndsAt.map { $0.timeIntervalSince(context.date) } ?? 0)
                }
                length.offset(y: Self.ringSize / 4)
            }
            RestControls(onAdjust: onAdjust) {
                onSkip()
                dismiss()
            }
        }
        .padding(.top, Space.s8)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) {
            $0.size.height
        } action: {
            height = $0
        }
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.bg)
        .onChange(of: workout.restEndsAt) { _, ends in
            if ends == nil { dismiss() }
        }
    }

    private func ring(remaining: TimeInterval) -> some View {
        let total = workout.restTotalSeconds
        let seconds = RestDock.seconds(remaining)
        return ZStack {
            RestRing(fraction: RestDock.fraction(remaining, of: total), lineWidth: 10)
            Text(verbatim: RestDock.clock(seconds))
                .restCountdown()
                .contentTransition(.numericText(countsDown: true))
                .foregroundStyle(Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.5)
                .padding(.horizontal, Space.s6)
        }
        .frame(width: Self.ringSize, height: Self.ringSize)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            seconds == 1 ? "Rest, 1 second left of \(total)" : "Rest, \(seconds) seconds left of \(total)")
    }

    /// "2:30", the whole rest, and the lengths to change it to under what a
    /// pick holds for. A pick sets the time left to that length, from now; a
    /// length off the list (after ±15) leaves none picked.
    private var length: some View {
        Menu {
            Picker(
                selection: Binding(
                    get: { workout.restTotalSeconds },
                    set: { preset in onPreset(preset) }
                )
            ) {
                ForEach(Self.presets, id: \.self) { preset in
                    Text(verbatim: RestDock.clock(preset))
                        .accessibilityLabel(Self.spoken(preset))
                        .tag(preset)
                }
            } label: {
                Text(keeps.title)
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: Space.s1) {
                Text(verbatim: RestDock.clock(workout.restTotalSeconds)).monospacedDigit()
                Image(systemName: "chevron.up.chevron.down").imageScale(.small).accessibilityHidden(true)
            }
            .font(.topsetCallout.weight(.medium))
            .foregroundStyle(Palette.ink2)
            .frame(minWidth: HitTarget.gym, minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // It sits inside the ring, which stays one size.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityLabel(Text(keeps.title))
        .accessibilityValue(Self.spoken(workout.restTotalSeconds))
    }

    private static func spoken(_ seconds: Int) -> Text {
        seconds == 1 ? Text("1 second") : Text("\(seconds) seconds")
    }
}
