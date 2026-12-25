import Testing

@testable import Training

extension ReadyProgramsTests {
    private static let broughtUp: [[Muscle]] = [
        [.chest], [.lats, .upperBack], [.sideDelts], [.biceps], [.triceps], [.quads], [.hamstrings], [.glutes],
        [.calves],
    ]

    @Test("bringing up a muscle leaves every other muscle of every program in its range", arguments: broughtUp)
    func bringUp(_ muscles: [Muscle]) {
        let gym = lifter(Self.everything, new: false)
        for program in ready.programs {
            let who = lifter(program.kit.map { Set($0) } ?? Self.everything, new: false)
            let week = ready.week(program, days: 4, for: who)
            let days = week.enumerated().map { index, day in
                BringUp.Day(
                    key: "\(index)",
                    lifts: day.lifts.enumerated().map {
                        .init(slotKey: "\(index).\($0)", exercise: $1.exercise, sets: $1.sets)
                    })
            }
            let rests = Dictionary(
                week.enumerated().flatMap { index, day in
                    day.lifts.enumerated().map { ("\(index).\($0)", $1.rest) }
                }, uniquingKeysWith: { first, _ in first })
            let raised = BringUp.plan(
                days, muscles: [muscles],
                for: .init(
                    experience: .intermediate, age: nil, goal: program.goal, exercise: exercise,
                    liftsToAdd: { muscle in
                        guard let lead = ReadyPrograms.focusLifts[muscle] else { return [] }
                        return ([lead] + (ready.lifts[lead]?.swaps ?? [])).filter(gym.canDo)
                    },
                    setSeconds: { 45 + ($0.slotKey.flatMap { rests[$0] ?? nil } ?? rest($0.exercise)) }))
            let after = BringUp.groups(in: raised, exercise: exercise)
            for (group, sets) in BringUp.groups(in: days, exercise: exercise) where group != muscles.first?.group {
                let range = min(sets, PeriodVolume.groupTargets[group]?.min ?? 0)
                let floor = BringUp.helpers.contains(group) ? sets * BringUp.held : range
                #expect(after[group] ?? 0 >= floor, "\(program.name), \(muscles): \(group) from \(sets)")
            }
        }
    }
}
