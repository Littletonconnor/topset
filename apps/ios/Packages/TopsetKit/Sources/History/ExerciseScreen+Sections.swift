import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The page's tabs, section titles and the rows several sections share.
extension ExerciseScreen {
    /// A hold's, carry's or cardio's own best, then Sets a week.
    var tabs: [Tab] { [.measure, .sets] }

    func title(of tab: Tab) -> String {
        switch tab {
        case .measure: measureBest?.title ?? ""
        case .sets: String(localized: "Sets a week")
        }
    }

    /// "Finding its weight" or "Settling in"; nil once Topset knows the lift.
    static func calibrationWords(_ state: CalibrationState) -> String? {
        switch state {
        case .finding: String(localized: "Finding its weight")
        case .settling: String(localized: "Settling in")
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
            sectionTitle("Sessions")
            SessionRows(
                rows: Array(rows.prefix(3)), topOnly: topOnly,
                more: rows.count > 3 ? ("All \(rows.count) sessions", rows.count) : nil,
                onMore: { showsSessions = true })
        }
    }

    /// "since Sep 4".
    static func since(_ date: Date) -> String {
        "since \(date.formatted(.dateTime.month(.abbreviated).day()))"
    }
}
