import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Records for 1 to 10 reps, and every session's sets.
extension ExerciseScreen {
    /// "Records": one row per rep count. Best is the heaviest load for at
    /// least that many reps, grey with its own count when a set for more
    /// reps stands for it; Now is what the latest estimate gives for those
    /// reps. A record from the latest session is blue.
    var recordsSection: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SectionLabel("Records")
            Grid(alignment: .leading, horizontalSpacing: Space.s3, verticalSpacing: 0) {
                GridRow {
                    Text("Reps")
                    Text("Best")
                    Text("When")
                    Text("Now").gridColumnAlignment(.trailing)
                }
                .font(.topsetMicro).textCase(.uppercase).foregroundStyle(Palette.ink3)
                .padding(.vertical, Space.s2)
                ForEach(records) { row in
                    Divider().overlay(Palette.separator)
                    recordRow(row, isNew: row.isExact && row.best?.day == newestSession)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s1)
            .background(Palette.surface1)
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }

    private func recordRow(_ row: RepRecords.Row<Date>, isNew: Bool) -> some View {
        let tint = isNew ? Palette.accentText : (row.isExact ? Palette.ink : Palette.ink3)
        return GridRow {
            Text(verbatim: "\(row.reps)").foregroundStyle(Palette.ink2)
            Text(verbatim: row.best.map { loadText($0.loadLb) } ?? "–")
                .fontWeight(row.isExact ? .bold : .medium).foregroundStyle(tint)
            Text(verbatim: when(row)).font(.topsetFootnote).foregroundStyle(isNew ? Palette.accentText : Palette.ink2)
            Text(verbatim: row.estimateLb.map { loadText($0) } ?? "–").foregroundStyle(Palette.ink2)
        }
        .font(.system(.subheadline, design: .rounded)).monospacedDigit()
        .lineLimit(1)
        .padding(.vertical, Space.s2)
        .accessibilityElement(children: .combine)
    }

    /// "Nov 28", or "5 reps · Nov 28" when a set for more reps stands for this count.
    private func when(_ row: RepRecords.Row<Date>) -> String {
        guard let best = row.best else { return "" }
        let day =
            Calendar.current.isDateInToday(best.day)
            ? String(localized: "Today") : best.day.formatted(.dateTime.day().month(.abbreviated))
        return row.isExact ? day : "\(best.reps) reps · \(day)"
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
                            if let figure = sessionFigure(session) {
                                Text(verbatim: figure)
                                    .font(.system(.footnote, design: .rounded, weight: .semibold)).monospacedDigit()
                                    .foregroundStyle(Palette.ink2)
                            }
                        }
                        SetChips(chips: DaySummary.chips(session.sets, exerciseID: exerciseID))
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

    /// "Est. 250", or a hold's, carry's or cardio's best: "1:05", "2,000 m".
    private func sessionFigure(_ session: ExerciseHistory.Session) -> String? {
        if let best = measureBest {
            return session.measure.map { best.text($0, scale: scale) }
        }
        return session.e1rmLb.map { "Est. \(loadText($0))" }
    }

    /// "Dec 12", or "Dec 12 · 6:40 PM" when two sessions share the day.
    private func date(_ session: ExerciseHistory.Session, shared: Bool) -> String {
        let text = session.date.formatted(.dateTime.day().month(.abbreviated))
        return shared ? "\(text) · \(session.date.formatted(date: .omitted, time: .shortened))" : text
    }
}
