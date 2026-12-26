import Contracts
import Foundation

/// The same program with friends, as the server would send it.
extension DemoFriends {
    /// Maya's program, from the link they sent.
    @MainActor
    var sharedProgram: SharedProgramRecord {
        var plan = DemoSeed.claudeProgram
        plan.name = "Strength and Size"
        plan.days = PlanKeys.assigningKeys(plan.days).map { day in
            var day = day
            for index in day.prescriptions.indices where day.prescriptions[index].target.loadLb != nil {
                day.prescriptions[index].target = .rpe
            }
            return day
        }
        return SharedProgramRecord(athleteID: Self.maya.id, displayName: Self.maya.name, plan: plan)
    }

    /// Maya a workout ahead in the same week, and Jo in their first with one done and their weights private.
    func together(on program: Program) -> ProgramTogetherRecord {
        let days = program.current?.plan.days ?? []
        return ProgramTogetherRecord(
            programID: program.id,
            partners: [
                partner(Self.maya, days, week: program.calendar?.currentWeek(now: today) ?? 1, done: 3),
                partner(Self.jo, days, week: 1, done: 1),
            ])
    }

    private func partner(
        _ person: Person, _ days: [ProgramDay], week: Int, done: Int
    ) -> ProgramPartnerRecord {
        let sharesWeights = person.id != Self.jo.id
        return ProgramPartnerRecord(
            athleteID: person.id, displayName: person.name, week: week, weeks: 8,
            days: days.map { .init(dayKey: $0.dayKey, name: $0.name, weekday: $0.weekday) },
            done: days.prefix(done).enumerated().map { index, day in
                PartnerWorkoutRecord(
                    sessionID: "ses_\(person.id)_\(index)", dayKey: day.dayKey,
                    localDate: max(self.day(0), ago(done - index)),
                    lifts: day.prescriptions.enumerated().map { place, slot in
                        FriendLiftRecord(
                            exerciseID: slot.exerciseID,
                            topSet: sharesWeights
                                ? .init(loadLb: Double(95 - place * 15), reps: 6 + place, rpe: 8) : nil,
                            newBest: place == 0 && index == 1)
                    })
            })
    }
}
