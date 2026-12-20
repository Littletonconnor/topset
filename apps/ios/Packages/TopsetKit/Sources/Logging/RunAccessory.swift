import DesignSystem
import SwiftUI
import Training

/// The run or walk you put away, riding above the tab bar on every tab like
/// the workout does: its time, distance and mile time, and Pause or Resume.
/// Tap it to go back to the live screen.
public struct RunAccessory: View {
    private let track: RunTrack
    private let walking: Bool
    private let onOpen: () -> Void
    private let onPause: () -> Void
    private let onResume: () -> Void
    /// Inline beside a shrunken tab bar, it keeps the clock and drops the line of detail.
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    public init(
        track: RunTrack, walking: Bool, onOpen: @escaping () -> Void, onPause: @escaping () -> Void,
        onResume: @escaping () -> Void
    ) {
        self.track = track
        self.walking = walking
        self.onOpen = onOpen
        self.onPause = onPause
        self.onResume = onResume
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            HStack(spacing: Space.s3) {
                Button(action: onOpen) {
                    HStack(spacing: Space.s3) {
                        Image(systemName: walking ? "figure.walk" : "figure.run").foregroundStyle(Palette.accentText)
                        Text(verbatim: timeText(track.seconds(at: timeline.date)))
                            .font(.system(.headline, weight: .semibold)).monospacedDigit()
                        if placement != .inline {
                            Text(verbatim: detail)
                                .font(.topsetFootnote).monospacedDigit()
                                .foregroundStyle(Palette.ink2)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint(walking ? "Opens the walk" : "Opens the run")
                Button(action: track.isPaused ? onResume : onPause) {
                    Image(systemName: track.isPaused ? "play.fill" : "pause.fill")
                        .foregroundStyle(Palette.ink)
                        .frame(minWidth: HitTarget.min, minHeight: HitTarget.min)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(track.isPaused ? "Resume" : "Pause")
            }
            .padding(.horizontal, Space.s4)
        }
    }

    /// "1.42 mi · 15:20 /mi", or Paused.
    private var detail: String {
        if track.isPaused { return String(localized: "Paused") }
        let unit = RunUnit(.current)
        let distance = String(format: "%.2f", DistanceUnit.long.value(ofMetres: track.metres))
        var parts = ["\(distance) \(unit == .mi ? "mi" : "km")"]
        if let pace = RunRecords.pace(metres: track.metres, seconds: track.seconds(at: .now), unit: unit),
            track.metres >= 50
        {
            parts.append("\(timeText(pace)) \(unit == .mi ? "/mi" : "/km")")
        }
        return parts.joined(separator: " · ")
    }
}
