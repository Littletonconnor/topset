import Contracts
import Store
import Training

/// One week of a plan as the lifter will meet it: a deload week takes sets
/// off and makes the weight lighter, so the Program and Day screens show the
/// numbers the workout will start with.
enum PlanWeek {
    /// The deload in force in `week`, or nil in a normal week.
    static func deload(in plan: ProgramSpec, week: Int) -> PlanDeload? {
        plan.deload?.weeks.contains(week) == true ? plan.deload : nil
    }

    /// The prescription for that week: in a deload, fewer sets, a lighter
    /// weight snapped to what the lifter's gym can load, and RPE 6 at most.
    static func prescription(_ prescription: Prescription, deload: PlanDeload?, gym: GymInput) -> Prescription {
        guard let deload else { return prescription }
        var lighter = prescription.eased
        lighter.sets = max(1, prescription.sets + deload.setsDelta)
        if case .load(let lb) = prescription.target, deload.loadPct != 0 {
            let exercise = Catalog.exercise(prescription.exerciseID)
            lighter.target = .load(
                lb: Loads.snap(
                    lb * Double(100 + deload.loadPct) / 100, loadingType: exercise?.loadingType ?? .machine,
                    gym: gym.forLift(exercise)))
        }
        return lighter
    }

    /// "One set fewer and lighter weights this week." for a deload, else where the
    /// next deload is.
    static func note(_ plan: ProgramSpec, week: Int) -> String? {
        if let deload = deload(in: plan, week: week) {
            let sets = -deload.setsDelta
            let fewer = sets == 0 ? nil : sets == 1 ? "One set fewer" : "\(sets) sets fewer"
            let lighter = deload.loadPct == 0 ? nil : "lighter weights"
            let parts = [fewer, lighter].compactMap { $0 }
            let words = parts.joined(separator: " and ")
            return parts.isEmpty ? "Deload week." : words.prefix(1).uppercased() + words.dropFirst() + " this week."
        }
        guard let next = plan.deload?.weeks.sorted().first(where: { $0 > week }) else { return nil }
        return "Week \(next) is the next deload."
    }
}
