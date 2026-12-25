extension BringUp {
    /// A week while sets move toward the muscles coming up.
    struct Week {
        var days: [Day]
        let muscles: [Muscle]
        let lifter: Lifter
        /// The fewest sets each group may drop to from its own lifts, and as a helper on others'. Only the groups
        /// most lifts help (`BringUp.helpers`) may go under their range that way.
        private let floors: [MuscleGroup: (own: Double, helper: Double)]
        /// Each day's sets before anything moved.
        private let counts: [Int]
        /// How long each day took before anything moved, in seconds.
        private let seconds: [Int]

        init(days: [Day], muscles: [Muscle], lifter: Lifter) {
            self.days = days
            self.muscles = muscles
            self.lifter = lifter
            counts = days.map(\.count)
            seconds = days.map { $0.seconds(lifter.setSeconds) }
            let share = (lifter.age ?? 0) >= 60 ? BringUp.heldPast60 : BringUp.held
            floors = BringUp.groups(in: days, exercise: lifter.exercise)
                .reduce(into: [:]) { floors, now in
                    let hold = max(ProgramFit.keepSets, now.value * share)
                    let range = PeriodVolume.groupTargets[now.key]?.min ?? 0
                    let own = min(now.value, max(hold, range))
                    floors[now.key] = (own: own, helper: BringUp.helpers.contains(now.key) ? min(now.value, hold) : own)
                }
        }

        /// Parts of one muscle share the most it may gain.
        mutating func raise(_ parts: [Muscle]) {
            let most = BringUp.added.max
            guard parts.count > 1, let group = parts.first?.group else {
                for part in parts { raise(part) { _ in true } }
                return
            }
            let now = BringUp.groups(in: days, exercise: lifter.exercise)[group] ?? 0
            for part in parts {
                raise(part) { (BringUp.groups(in: $0.days, exercise: $0.lifter.exercise)[group] ?? 0) < now + most }
            }
        }

        private mutating func raise(_ muscle: Muscle, while mayGrow: (Week) -> Bool) {
            let now = sets(of: muscle)
            let floor = ProgramFit.focusFloor[lifter.experience] ?? 12
            let goal = min(max(floor, now + BringUp.added.min), now + BringUp.added.max)
            while sets(of: muscle) < goal, mayGrow(self) {
                let before = days.map(\.count)
                guard addSet(muscle) || addLift(muscle) else { return }
                for day in days.indices {
                    for _ in 0..<max(0, days[day].count - before[day]) { makeRoom(on: day) }
                }
            }
        }

        /// Each day with its muscles to bring up first. A strength day keeps its big lift first.
        var ordered: [Day] {
            days.map { day in
                let kept = lifter.goal == .strength ? 1 : 0
                let rest = day.lifts.dropFirst(kept)
                let lifts = day.lifts.prefix(kept) + rest.filter(comesUp) + rest.filter { !comesUp($0) }
                return Day(key: day.key, lifts: Array(lifts))
            }
        }

        private func sets(of muscle: Muscle) -> Double {
            BringUp.sets(of: muscle, in: days, exercise: lifter.exercise)
        }

        private func trains(_ muscle: Muscle, with exercise: String) -> Bool {
            guard let input = lifter.exercise(exercise) else { return false }
            return MuscleCredits(input).muscles.contains { $0.0 == muscle && $0.1 == MuscleCredits.primary }
        }

        private func comesUp(_ lift: Lift) -> Bool { muscles.contains { trains($0, with: lift.exercise) } }

        /// One more set on the muscle's lift with the fewest.
        private mutating func addSet(_ muscle: Muscle) -> Bool {
            var best: (day: Int, lift: Int)?
            for day in days.indices {
                for (index, lift) in days[day].lifts.enumerated()
                where trains(muscle, with: lift.exercise) && lift.sets < BringUp.liftSets.upperBound
                    && canGrow(day, by: 1, of: lift) && hasRoom(for: lift.exercise, sets: 1)
                {
                    if best.map({ lift.sets < days[$0.day].lifts[$0.lift].sets }) ?? true { best = (day, index) }
                }
            }
            guard let best else { return false }
            days[best.day].lifts[best.lift].sets += 1
            return true
        }

        /// A new lift for the muscle, on the day with the fewest that trains the same half of the body.
        private mutating func addLift(_ muscle: Muscle) -> Bool {
            let sets = BringUp.liftSets.lowerBound
            let free = lifter.liftsToAdd(muscle).first { id in
                hasRoom(for: id, sets: sets) && !days.contains { $0.lifts.contains { $0.exercise == id } }
            }
            guard let free else { return false }
            let lift = Lift(slotKey: nil, exercise: free, sets: sets)
            let open = days.indices.filter {
                days[$0].lifts.count < BringUp.mostLifts && canGrow($0, by: sets, of: lift)
            }
            let near = open.filter { suits(muscle, day: days[$0]) }
            let day = (near.isEmpty ? open : near).min { days[$0].lifts.count < days[$1].lifts.count }
            guard let day else { return false }
            days[day].lifts.append(lift)
            return true
        }

        private func canGrow(_ day: Int, by sets: Int, of lift: Lift) -> Bool {
            days[day].count + sets <= counts[day] + BringUp.longer
                && days[day].seconds(lifter.setSeconds) + sets * lifter.setSeconds(lift)
                    <= seconds[day] + BringUp.longerSeconds
        }

        private func suits(_ muscle: Muscle, day: Day) -> Bool {
            let legs: Set<MuscleGroup> = [.quads, .hamstrings, .glutes, .calves]
            guard let group = muscle.group else { return false }
            return day.lifts.compactMap { lifter.exercise($0.exercise) }.contains { input in
                MuscleCredits(input).groups.contains { $0.1 == 1 && legs.contains($0.0) == legs.contains(group) }
            }
        }

        /// Takes a set off the lift that day whose muscle has the most to spare.
        private mutating func makeRoom(on day: Int) {
            let totals = BringUp.groups(in: days, exercise: lifter.exercise)
            let spare = days[day].lifts.map { spare($0, totals: totals) }
            guard let most = spare.compactMap({ $0 }).max(), let index = spare.firstIndex(of: most) else { return }
            days[day].lifts[index].sets -= 1
        }

        /// Sets the lift's muscles have above their floors; nil when it can't give one.
        private func spare(_ lift: Lift, totals: [MuscleGroup: Double]) -> Double? {
            guard lift.sets > BringUp.liftSets.lowerBound, !comesUp(lift), let input = lifter.exercise(lift.exercise)
            else { return nil }
            let left = MuscleCredits(input).groups.map { group, credit in
                let floor = floors[group].map { credit == MuscleCredits.primary ? $0.own : $0.helper } ?? 0
                return (totals[group] ?? 0) - credit - floor
            }
            return left.min().flatMap { $0 >= 0 ? $0 : nil }
        }

        /// Whether every muscle the exercise trains stays under the top of its range.
        private func hasRoom(for exercise: String, sets: Int) -> Bool {
            guard let input = lifter.exercise(exercise) else { return false }
            let totals = BringUp.groups(in: days, exercise: lifter.exercise)
            return MuscleCredits(input).groups.allSatisfy { group, credit in
                let top = PeriodVolume.groupTargets[group]?.max ?? .infinity
                return (totals[group] ?? 0) + credit * Double(sets) <= top
            }
        }
    }
}

extension BringUp.Day {
    fileprivate var count: Int { lifts.reduce(0) { $0 + $1.sets } }

    fileprivate func seconds(_ setSeconds: (BringUp.Lift) -> Int) -> Int {
        lifts.reduce(0) { $0 + $1.sets * setSeconds($1) }
    }
}
