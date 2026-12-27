import DesignSystem
import Store
import SwiftUI
import Training

/// A workout and cardio under way at once, in the one bar above the tabs: each
/// one's symbol and clock. A tap opens the bubble with both.
public struct BothAccessory: View {
    private let workout: Workout
    private let track: RunTrack
    private let activity: CardioActivity
    /// Given where the bar is on the screen, for the bubble to grow out of.
    private let onOpen: (CGRect) -> Void

    @State private var frame = CGRect.zero

    public init(
        workout: Workout, track: RunTrack, activity: CardioActivity, onOpen: @escaping (CGRect) -> Void
    ) {
        self.workout = workout
        self.track = track
        self.activity = activity
        self.onOpen = onOpen
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let lifting = WorkoutClock(workout, at: timeline.date)
            let cardio = timeText(track.seconds(at: timeline.date))
            Button {
                onOpen(frame)
            } label: {
                HStack(spacing: Space.s4) {
                    clock(lifting.symbol, lifting.text, ink: lifting.isHot ? Palette.accentText : Palette.ink)
                    clock(
                        track.isPaused ? "pause.fill" : activity.symbol, cardio,
                        ink: track.isPaused ? Palette.ink2 : Palette.ink)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .padding(.horizontal, Space.s4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Workout and \(activity.title)"))
            .accessibilityValue(Text(verbatim: "\(lifting.text), \(cardio)"))
            .accessibilityHint("Shows both")
        }
        .inFixedShape()
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .global)
        } action: {
            frame = $0
        }
    }

    private func clock(_ symbol: String, _ time: String, ink: Color) -> some View {
        HStack(spacing: Space.s2) {
            Image(systemName: symbol).foregroundStyle(Palette.accentText)
            Text(verbatim: time)
                .font(.system(.headline, weight: .semibold)).monospacedDigit()
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}
