import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The page's tabs, section titles and the rows several sections share.
extension ExerciseScreen {
    /// A hold's or carry's drawing, and how sure Topset is of it.
    var header: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            SceneCard(
                exerciseID, title: Text(verbatim: Catalog.name(exerciseID)), detail: Text(verbatim: subtitle),
                size: .strip)
            if hasNotes { notes }
        }
        .padding(.top, Space.s2)
    }

    var hasNotes: Bool { pinned != nil || calibration.flatMap { Self.calibrationWords($0.state) } != nil }

    /// "Finding its weight" and the pinned note.
    var notes: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            if let words = calibration.flatMap({ Self.calibrationWords($0.state) }) {
                Badge(verbatim: words)
            }
            if let pinned {
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    Image(systemName: "pin").foregroundStyle(Palette.ink3)
                    Text(verbatim: pinned)
                }
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// A hold's or carry's own best, then Sets a week.
    var tabs: [Tab] { [.measure, .sets] }

    func title(of tab: Tab) -> String {
        switch tab {
        case .measure: measureBest?.title ?? ""
        case .sets: String(localized: "Sets a week")
        }
    }

    /// "Finding its weight" or "Its weight is settling in"; nil once Topset knows the lift.
    static func calibrationWords(_ state: CalibrationState) -> String? {
        switch state {
        case .finding: String(localized: "Finding its weight")
        case .settling: String(localized: "Its weight is settling in")
        case .calibrated: nil
        }
    }

    /// A section's title over its card: "Records", "Sessions".
    func sectionTitle(_ title: LocalizedStringKey, trailing: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength: Space.s2)
            if let trailing {
                Text(verbatim: trailing).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .padding(.top, Space.s2)
    }

    /// Records, then the latest three sessions and All N sessions.
    @ViewBuilder
    func recordsAndSessions(topOnly: Bool = false, showsRecords: Bool = true) -> some View {
        if showsRecords, !records.cells.isEmpty {
            sectionTitle("Records")
            RecordsCard(records: records)
        }
        if !rows.isEmpty {
            sectionTitle("Workouts")
            SessionRows(
                rows: Array(rows.prefix(3)), topOnly: topOnly,
                more: rows.count > 3 ? ("All \(rows.count) workouts", rows.count) : nil,
                onMore: { showsSessions = true })
        }
    }

    /// "since Sep 4" this year, "since Dec 22, 2025" before it.
    nonisolated static func since(_ date: Date, now: Date = .now) -> String {
        let thisYear = Calendar.current.isDate(date, equalTo: now, toGranularity: .year)
        let day = Date.FormatStyle.dateTime.month(.abbreviated).day()
        let style = thisYear ? day : day.year()
        return "since \(date.formatted(style))"
    }
}
