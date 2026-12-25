extension ReadyPrograms {
    /// The lift a muscle to bring up gains when its own can't hold more sets.
    /// Its swaps stand in where the gym lacks it.
    public static let focusLifts: [Muscle: String] = [
        .chest: "pec-deck", .lats: "lat-pulldown", .upperBack: "seated-cable-row", .sideDelts: "cable-lateral-raise",
        .rearDelts: "reverse-pec-deck", .biceps: "incline-dumbbell-curl",
        .triceps: "overhead-cable-triceps-extension", .quads: "leg-extension", .hamstrings: "seated-leg-curl",
        .glutes: "barbell-hip-thrust", .calves: "standing-calf-raise",
    ]

    /// The week with each muscle to bring up trained early in its workouts and
    /// given the sets the fit check looks for, as far as every muscle's range
    /// allows. A strength day keeps its big lift first.
    public func focused(_ days: [Day], on muscles: [Muscle], goal: Goal, for lifter: Lifter) -> [Day] {
        guard !muscles.isEmpty else { return days }
        var week = Focused(days: days, muscles: muscles, goal: goal, lifter: lifter)
        for muscle in muscles {
            let lead = Self.focusLifts[muscle].map { [$0] + (lifts[$0]?.swaps ?? []) } ?? []
            week.bringUp(muscle, extra: lead.filter(lifter.canDo))
        }
        return week.days.map { day in
            let kept = goal == .strength ? 1 : 0
            let isFocus = { (lift: Lift) in muscles.contains { lifter.trains($0, with: lift) } }
            let rest = day.lifts.dropFirst(kept)
            let order = day.lifts.prefix(kept) + rest.filter(isFocus) + rest.filter { !isFocus($0) }
            return Day(name: day.name, lifts: Array(order))
        }
    }

    /// A week while sets are added for a muscle.
    private struct Focused {
        var days: [Day]
        /// Every muscle being brought up.
        let muscles: [Muscle]
        let goal: Goal
        let lifter: Lifter

        mutating func bringUp(_ muscle: Muscle, extra: [String]) {
            let floor = ProgramFit.focusFloor[lifter.experience] ?? 12
            // Sets taken to make room count only when the muscle got one for them.
            var kept = days
            while sets(of: muscle) < floor {
                if addSet(muscle) || addLift(muscle, from: extra) {
                    kept = days
                } else if !makeRoom() {
                    break
                }
            }
            days = kept
        }

        private func sets(of muscle: Muscle) -> Double {
            days.flatMap(\.lifts).reduce(0) { $0 + lifter.credit(muscle, from: $1) * Double($1.sets) }
        }

        /// One more set on the muscle's lift with the fewest.
        private mutating func addSet(_ muscle: Muscle) -> Bool {
            var best: (day: Int, lift: Int)?
            for day in days.indices {
                for (index, lift) in days[day].lifts.enumerated()
                where lifter.trains(muscle, with: lift) && lift.sets < ReadyPrograms.liftSets.upperBound
                    && hasRoom(for: lift.exercise, sets: 1)
                {
                    if best.map({ lift.sets < days[$0.day].lifts[$0.lift].sets }) ?? true { best = (day, index) }
                }
            }
            guard let best else { return false }
            days[best.day].lifts[best.lift].sets += 1
            return true
        }

        /// A new lift for the muscle, on the day with the fewest lifts that doesn't have it.
        private mutating func addLift(_ muscle: Muscle, from extra: [String]) -> Bool {
            let sets = ReadyPrograms.liftSets.lowerBound
            for day in days.indices.sorted(by: { days[$0].lifts.count < days[$1].lifts.count }) {
                let taken = Set(days[day].lifts.map(\.exercise))
                let free = extra.first { id in
                    let lift = Lift(exercise: id, sets: sets, reps: Bounds(min: 10, max: 15))
                    return !taken.contains(id) && lifter.trains(muscle, with: lift) && hasRoom(for: id, sets: sets)
                }
                guard let free else { continue }
                // As short as the day's other small lifts rest, in a program with rests of its own.
                let rest = days[day].lifts.compactMap(\.rest).min()
                days[day].lifts.append(Lift(exercise: free, sets: sets, reps: Bounds(min: 10, max: 15), rest: rest))
                return true
            }
            return false
        }

        /// Takes a set off another lift in a group with no room for a new lift, so one for the
        /// muscle fits: a row gives way to a pulldown when lats come up.
        private mutating func makeRoom() -> Bool {
            let totals = ReadyPrograms.sets(days, exercise: lifter.exercise)
            let lift = Double(ReadyPrograms.liftSets.lowerBound)
            let full = Set(MuscleGroup.allCases.filter { (totals[$0] ?? 0) + lift > range($0).max })
            var most: (day: Int, lift: Int)?
            for day in days.indices {
                for (index, lift) in days[day].lifts.enumerated() where canGive(lift, to: full, totals: totals) {
                    if most.map({ lift.sets >= days[$0.day].lifts[$0.lift].sets }) ?? true { most = (day, index) }
                }
            }
            guard let most else { return false }
            days[most.day].lifts[most.lift].sets -= 1
            return true
        }

        /// A lift for none of the muscles coming up, with a set to spare for each muscle it trains.
        private func canGive(_ lift: Lift, to full: Set<MuscleGroup>, totals: [MuscleGroup: Double]) -> Bool {
            guard lift.sets > ReadyPrograms.liftSets.lowerBound, let input = lifter.exercise(lift.exercise),
                !muscles.contains(where: { lifter.trains($0, with: lift) })
            else { return false }
            let groups = MuscleCredits(input).groups
            return groups.contains { full.contains($0.0) }
                && groups.allSatisfy { (totals[$0.0] ?? 0) - $0.1 >= range($0.0).min }
        }

        private func range(_ group: MuscleGroup) -> Bounds {
            ReadyPrograms.range(group, goal: goal, days: days.count, experience: lifter.experience)
        }

        /// Whether every muscle the exercise trains stays under the top of its range.
        private func hasRoom(for exercise: String, sets: Int) -> Bool {
            guard let input = lifter.exercise(exercise) else { return false }
            let totals = ReadyPrograms.sets(days, exercise: lifter.exercise)
            return MuscleCredits(input).groups.allSatisfy { group, credit in
                (totals[group] ?? 0) + credit * Double(sets) <= range(group).max
            }
        }
    }
}

extension ReadyPrograms.Lifter {
    /// How much of each set counts for the muscle: 1 as its main one, half as a helper.
    func credit(_ muscle: Muscle, from lift: ReadyPrograms.Lift) -> Double {
        guard let input = exercise(lift.exercise) else { return 0 }
        return MuscleCredits(input).muscles.first { $0.0 == muscle }?.1 ?? 0
    }

    /// Whether the lift is there for the muscle.
    func trains(_ muscle: Muscle, with lift: ReadyPrograms.Lift) -> Bool {
        credit(muscle, from: lift) == MuscleCredits.primary
    }
}
