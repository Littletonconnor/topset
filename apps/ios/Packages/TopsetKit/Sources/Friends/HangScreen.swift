import DesignSystem
import Foundation
import SwiftUI
import Training

/// A dead hang against the clock: a few seconds to get to the bar, then the
/// time in numbers to read from it, until Stop. Leaving before Stop saves nothing.
struct HangScreen: View {
    let race: Race
    /// Seconds held.
    let onStop: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var opened = Date.now
    @State private var covered: CGFloat = 120

    /// Long enough to put the phone down and grab the bar.
    static let ready = 5
    /// As long as the server takes.
    static let longest = 3600

    /// Seconds hung, below 0 while they get ready.
    static func held(from opened: Date, at now: Date) -> Int {
        // The clock ticks on the second, give or take a hair.
        min(Int((now.timeIntervalSince(opened) + 0.05).rounded(.down)) - ready, longest)
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: opened, by: 1)) { timeline in
                scene(Self.held(from: opened, at: timeline.date))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
            }
        }
        .pageWidth()
        .environment(\.colorScheme, .dark)
        .preferredColorScheme(.dark)
        .keepsScreenOn()
    }

    private func scene(_ held: Int) -> some View {
        SkyScene(light: .dusk, covered: covered) {
            VStack(spacing: 0) {
                Text(verbatim: held < 0 ? String(localized: "Grab the bar") : best).font(.topsetHeadline)
                Text(verbatim: held < 0 ? "\(-held)" : FigureText.duration(held))
                    .runFigure(lead: true)
                    .contentTransition(.numericText())
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, Space.s4)
            .accessibilityElement(children: .combine)
        } picture: { place in
            BarHang(hangers: [race.me.id], me: race.me.id, toBest: toBest(held), light: .dusk, place: place) {
                _, size in
                RaceFace(side: race.me, size: size)
            }
        }
        .picturePanel(covered: $covered) {
            PrimaryButton("Stop") {
                // Read as it is tapped, and not as the clock last drew.
                let seconds = Self.held(from: opened, at: .now)
                if seconds > 0 { onStop(seconds) }
                dismiss()
            }
        }
        .cue(trigger: held) { _, now in now == 0 ? .restOver : (-3..<0).contains(now) ? .restTick : nil }
    }

    /// How much of the time to beat has gone; nil with nobody's best to go by.
    private func toBest(_ held: Int) -> Double? {
        race.sides.compactMap(\.best).max().map { Double(max(0, held)) / Double(max($0, 1)) }
    }

    /// "Maya’s best is 0:58": the time to beat.
    private var best: String {
        let leader = race.sides.max { ($0.best ?? 0) < ($1.best ?? 0) }
        guard let leader, let time = leader.best.map(FigureText.duration) else { return String(localized: "Hold on") }
        return leader.me
            ? String(localized: "Your best is \(time)") : String(localized: "\(leader.firstName)’s best is \(time)")
    }
}

extension View {
    /// For a screen read from across the room, with nobody to touch it.
    func keepsScreenOn() -> some View {
        onAppear { UIApplication.shared.isIdleTimerDisabled = true }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
