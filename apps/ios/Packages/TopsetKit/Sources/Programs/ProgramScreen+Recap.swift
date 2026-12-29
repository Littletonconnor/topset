import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The program's recap on the program's screen, without an AI: in the deload
/// week and once the program ends, each lift's first best set against its
/// best since, for the lifts that went up.
extension ProgramScreen {
    /// True in a deload week of the running program, or once it has ended.
    var showsRecap: Bool {
        guard isActive else { return true }
        guard let week = currentWeek, let deload = program.current?.plan.deload else { return false }
        return deload.weeks.contains(week) && program.calendar?.isEasy(week: week) != true
    }

    /// Changes when a workout is added or edited, or the week rolls into a deload.
    var recapKey: Int {
        var hasher = Hasher()
        hasher.combine(showsRecap)
        hasher.combine(workouts.count)
        hasher.combine(workouts.lazy.map(\.updatedAt).max())
        return hasher.finalize()
    }

    /// Reads the sets here, then works the recap out off the main actor.
    func loadRecap() async {
        guard showsRecap else {
            recap = nil
            return
        }
        let lifts = recapLifts()
        recap = await Task.detached(priority: .userInitiated) { BlockRecap(lifts) }.value
    }

    /// This program's own workouts' working sets by lift, deload weeks left out, oldest first.
    private func recapLifts() -> [BlockRecap.Lift] {
        let own = workouts.filter { $0.programID == program.id && !$0.deload }.sorted { $0.startedAt < $1.startedAt }
        var order: [String] = []
        var lifts: [String: BlockRecap.Lift] = [:]
        for workout in own {
            for exercise in workout.orderedExercises {
                let sets = exercise.orderedSets.filter { $0.isLogged && $0.type.isWork }.counted
                guard !sets.isEmpty else { continue }
                if lifts[exercise.exerciseID] == nil {
                    order.append(exercise.exerciseID)
                    lifts[exercise.exerciseID] = BlockRecap.Lift(
                        id: exercise.exerciseID, name: exercise.name, sessions: [])
                }
                lifts[exercise.exerciseID]?.sessions.append(sets)
            }
        }
        return order.compactMap { lifts[$0] }
    }

    /// A row per lift that went up, and in the deload week why it's lighter. Nothing when none has yet. Once the
    /// program is over the sky says how many.
    @ViewBuilder var recapSection: some View {
        if let recap, let headline = recap.headline {
            VStack(alignment: .leading, spacing: Space.s2) {
                if !isFinished {
                    Text(verbatim: headline).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        .padding(.horizontal, Space.s1)
                }
                VStack(spacing: 0) {
                    ForEach(recap.rows) { row in
                        if row.id != recap.rows.first?.id { Divider().padding(.leading, Space.s4 + 44 + Space.s3) }
                        Button {
                            onRoute(.exercise(id: row.id))
                        } label: {
                            LiftGainRow(
                                row.id, name: row.name, gained: row.gain.up,
                                detail: String(localized: "from \(row.gain.from)"), now: row.best)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .cardSurface()
                if isActive {
                    Text("Deload week: fewer sets and lighter weights clear fatigue, so you start fresh after it.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s1)
                }
            }
        }
    }
}
