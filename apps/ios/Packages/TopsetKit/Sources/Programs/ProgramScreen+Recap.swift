import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// The block's recap on the program's screen, without an AI: in the deload
/// week and once the program ends, each lift's first best set against its
/// best since, for the lifts that went up.
extension ProgramScreen {
    /// True in a deload week of the running program, or once it has ended.
    var showsRecap: Bool {
        guard isActive else { return true }
        guard let week = currentWeek, let deload = program.current?.plan.deload else { return false }
        return deload.weeks.contains(week)
    }

    /// Worked out from this program's own workouts, deload weeks left out,
    /// oldest first. Run from `.task` when the workouts change, never in `body`.
    func makeRecap() -> BlockRecap? {
        guard showsRecap else { return nil }
        let own = workouts.filter { $0.programID == program.id && !$0.deload }.sorted { $0.startedAt < $1.startedAt }
        var order: [String] = []
        var lifts: [String: BlockRecap.Lift] = [:]
        for workout in own {
            for exercise in workout.orderedExercises {
                let sets = exercise.orderedSets.filter { $0.isLogged && $0.type != .warmup }.map(\.input)
                guard !sets.isEmpty else { continue }
                if lifts[exercise.exerciseID] == nil {
                    order.append(exercise.exerciseID)
                    lifts[exercise.exerciseID] = BlockRecap.Lift(
                        id: exercise.exerciseID, name: exercise.name, sessions: [])
                }
                lifts[exercise.exerciseID]?.sessions.append(sets)
            }
        }
        return BlockRecap(order.compactMap { lifts[$0] })
    }

    /// "3 of 5 lifts went up this block.", a row per lift, and in the deload
    /// week why it's lighter. Nothing when no lift has two sessions yet.
    @ViewBuilder
    var recapSection: some View {
        if let recap, let headline = recap.headline {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(verbatim: headline).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    .padding(.horizontal, Space.s1)
                if !recap.rows.isEmpty {
                    Card {
                        VStack(spacing: Space.s3) {
                            ForEach(recap.rows) { row in
                                if row.id != recap.rows.first?.id { Divider() }
                                HStack(alignment: .firstTextBaseline) {
                                    Text(verbatim: row.name).font(.topsetBody).foregroundStyle(Palette.ink)
                                    Spacer(minLength: Space.s3)
                                    Text(verbatim: row.text).font(.topsetBody).monospacedDigit()
                                        .foregroundStyle(Palette.ink2)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                }
                if isActive {
                    Text("This week is lighter on purpose, so next week's loads land.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .padding(.horizontal, Space.s1)
                }
            }
        }
    }
}
