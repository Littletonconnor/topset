import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// The page's tabs, section titles and the figures several tabs share.
extension ExerciseScreen {
    /// Est. 1RM, Top set, Sets a week; a hold, carry or cardio's own best
    /// and Sets a week; a lift with no estimate, Sets a week alone.
    var tabs: [Tab] {
        if measureBest != nil { return [.measure, .sets] }
        if history?.latest == nil { return [.sets] }
        return [.e1rm, .topSet, .sets]
    }

    func title(of tab: Tab) -> String {
        switch tab {
        case .e1rm: String(localized: "Est. 1RM")
        case .topSet: String(localized: "Top set")
        case .measure: measureBest?.title ?? ""
        case .sets: String(localized: "Sets a week")
        }
    }

    /// The one milestone the card aims at: the first above the best estimate
    /// ever, so a lower latest session never shows one already passed.
    static func milestone(_ figures: ExerciseHistory.Figures, loading: LoadingType) -> Milestone {
        Milestone.next(above: figures.bestLb ?? 0, loading: loading)
    }

    /// The gym to draw the estimate on, or nil when there is no honest bar to
    /// draw: not a barbell lift, or a working set lighter than the empty bar,
    /// so the lifter uses some other bar.
    static func barGym(_ history: ExerciseHistory, gym: GymInput, loading: LoadingType) -> GymInput? {
        guard loading == .barbell else { return nil }
        let underBar = history.sessions.contains { session in
            session.sets.contains { $0.type != .warmup && ($0.loadLb ?? gym.barLb) < gym.barLb }
        }
        return underBar ? nil : gym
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
