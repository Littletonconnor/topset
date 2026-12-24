import DesignSystem
import SwiftUI
import Training

/// The run, class or other cardio you put away, riding above the tab bar on every tab like
/// the workout does: its time, distance and mile time (or heart rate), and Pause or Resume.
/// Tap it to go back to the live screen.
public struct RunAccessory: View {
    private let track: RunTrack
    private let activity: CardioActivity
    private let onOpen: () -> Void
    private let onPause: () -> Void
    private let onResume: () -> Void
    /// Inline beside a shrunken tab bar, it keeps the clock and drops the line of detail.
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    public init(
        track: RunTrack, activity: CardioActivity, onOpen: @escaping () -> Void, onPause: @escaping () -> Void,
        onResume: @escaping () -> Void
    ) {
        self.track = track
        self.activity = activity
        self.onOpen = onOpen
        self.onPause = onPause
        self.onResume = onResume
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            HStack(spacing: Space.s3) {
                Button(action: onOpen) {
                    HStack(spacing: Space.s3) {
                        Image(systemName: activity.symbol).foregroundStyle(Palette.accentText)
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
                .accessibilityLabel(Text(verbatim: activity.title))
                .accessibilityValue(Text(verbatim: spoken(at: timeline.date)))
                .accessibilityHint("Opens it full screen")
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

    private func spoken(at date: Date) -> String { "\(timeText(track.seconds(at: date))), \(detail)" }

    /// "1.42 mi · 15:20 /mi", "Spin class · 148 bpm", or Paused.
    private var detail: String {
        if track.isPaused { return String(localized: "Paused") }
        guard activity.measure != .time else {
            let bpm = track.latestBpm(at: .now).flatMap { $0.age <= 60 ? "\($0.bpm) bpm" : nil }
            return [activity.title, bpm].compactMap(\.self).joined(separator: " · ")
        }
        let unit = RunUnit(.current)
        let distance = String(format: "%.2f", DistanceUnit.long.value(ofMetres: track.metres))
        var parts = ["\(distance) \(unit == .mi ? "mi" : "km")"]
        if activity.isOnFoot,
            let pace = RunRecords.pace(metres: track.metres, seconds: track.seconds(at: .now), unit: unit),
            track.metres >= 50
        {
            parts.append("\(timeText(pace)) \(unit == .mi ? "/mi" : "/km")")
        }
        return parts.joined(separator: " · ")
    }
}
