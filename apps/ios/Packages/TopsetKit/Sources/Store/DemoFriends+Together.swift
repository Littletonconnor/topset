import Contracts
import Foundation

/// The same program with friends, as the server would send it.
extension DemoFriends {
    /// Maya's program, from the link they sent.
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
}
