import DesignSystem
import Store
import Training

extension PlanReview {
    /// The shared review body for this plan change.
    /// - Parameters:
    ///   - drafter: the AI whose draft you edited, to tag each change.
    ///   - clear: said when nothing is worth a look.
    ///   - newProgram: true for a brand-new program, which lists its days in
    ///     full instead and has no before to compare its weekly sets with.
    func sections(drafter: String? = nil, clear: String? = nil, newProgram: Bool = false) -> ReviewSections {
        ReviewSections(
            lines: program.map { ReviewSections.Line($0.label, before: $0.before, after: $0.after) },
            days: newProgram ? [] : days.map { day($0, drafter: drafter) },
            volume: volume.map {
                MuscleSleeve.Row(
                    $0.name, exerciseID: $0.group.liftID, before: newProgram ? nil : $0.before, after: $0.after,
                    range: $0.range)
            },
            warnings: warnings.map { ReviewSections.Warning($0.title, detail: $0.detail) },
            clear: clear,
            comparesVolume: !newProgram)
    }

    private func day(_ day: Day, drafter: String?) -> ReviewSections.Day {
        let count = day.changes.count
        let side =
            day.isRemoved ? "Day removed" : day.isNew ? "New day" : count == 1 ? "1 change" : "\(count) changes"
        let changes = day.changes.map { change in
            let tag: String? =
                switch change.author {
                case .drafter: drafter
                case .you: "You"
                case nil: nil
                }
            let kind: ExerciseChangeRow.Kind =
                switch change.kind {
                case .added: .added
                case .removed: .removed
                case .changed, .swapped: .changed
                }
            let replaced = change.replacedExerciseID.map { "Replaces \(Catalog.name($0))" }
            return ReviewSections.Change(
                id: change.slotKey, kind: kind, exerciseID: change.exerciseID, name: Catalog.name(change.exerciseID),
                before: change.kind == .swapped ? nil : change.before, after: change.after, note: replaced, tag: tag,
                tagIsYours: change.author == .you)
        }
        return ReviewSections.Day(
            id: day.dayKey, title: day.title, side: side, unchanged: day.unchanged, changes: changes)
    }
}
