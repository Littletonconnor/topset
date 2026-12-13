import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Best weight for each rep count, and every session's sets.
extension ExerciseScreen {
    /// "Best weight for": the heaviest you've lifted for each rep count, one
    /// tile each, the newest record in blue.
    var repMaxSection: some View {
        let newest = maxes.max { $0.date < $1.date }?.reps
        return VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Best weight for")
            HStack(spacing: Space.s2) {
                ForEach(maxes.prefix(5)) { best in
                    VStack(spacing: 1) {
                        Text(best.reps == 1 ? "1 rep" : "\(best.reps) reps")
                            .font(.topsetMicro).foregroundStyle(Palette.ink3)
                        Text(verbatim: loadText(best.loadLb))
                            .font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit()
                            .foregroundStyle(best.reps == newest ? Palette.accentText : Palette.ink)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Text(verbatim: best.date.formatted(.dateTime.day().month(.abbreviated)))
                            .font(.topsetMicro).foregroundStyle(Palette.ink3)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Space.s2)
                    .background(
                        best.reps == newest ? Palette.accentText.opacity(0.12) : Palette.surface1,
                        in: .rect(cornerRadius: Radius.md)
                    )
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    /// Every session's sets as History's chips, newest first, with its estimate.
    func sessions(_ history: ExerciseHistory) -> some View {
        let shared = figures.sharedDayIDs
        return VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Sessions")
            VStack(spacing: 0) {
                ForEach(Array(history.sessions.prefix(30).enumerated()), id: \.element.id) { index, session in
                    if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    VStack(alignment: .leading, spacing: Space.s2) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: date(session, shared: shared.contains(session.id)))
                                .font(.topsetFootnote.weight(.semibold)).monospacedDigit()
                                .foregroundStyle(dayIDs.contains(session.id) ? Palette.accentText : Palette.ink2)
                            Spacer(minLength: Space.s2)
                            if let e1rm = session.e1rmLb {
                                Text(verbatim: "Est. \(loadText(e1rm))")
                                    .font(.system(.footnote, design: .rounded, weight: .semibold)).monospacedDigit()
                                    .foregroundStyle(Palette.ink2)
                            }
                        }
                        SetChips(chips: DaySummary.chips(session.sets))
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(dayIDs.contains(session.id) ? Palette.accentText.opacity(0.12) : .clear)
                    .accessibilityElement(children: .combine)
                }
            }
            .background(Palette.surface1)
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }

    /// "Dec 12", or "Dec 12 · 6:40 PM" when two sessions share the day.
    private func date(_ session: ExerciseHistory.Session, shared: Bool) -> String {
        let text = session.date.formatted(.dateTime.day().month(.abbreviated))
        return shared ? "\(text) · \(session.date.formatted(date: .omitted, time: .shortened))" : text
    }
}
