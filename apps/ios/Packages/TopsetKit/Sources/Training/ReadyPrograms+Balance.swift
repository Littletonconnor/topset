extension ReadyPrograms {
    /// Brings a fitted week back into range: takes a set off a muscle over it
    /// and gives one to a muscle under it, never pushing another out of its own.
    struct Balance {
        var days: [Day]
        let goal: Goal
        let lifter: Lifter

        /// A lift's place in the week.
        private struct Place {
            let day: Int
            let lift: Int
        }

        func balanced() -> [Day] {
            var week = self
            for group in MuscleGroup.allCases {
                for step in [-1, 1] {
                    while week.move(group, by: step) {}
                }
            }
            return week.days
        }

        private func range(_ group: MuscleGroup) -> Bounds {
            ReadyPrograms.range(group, goal: goal, days: days.count, experience: lifter.experience)
        }

        /// Adds or takes one set of the group's own lifts; false when the group
        /// is in range or no lift can give or take one. A lift down to its
        /// fewest sets comes out whole once no other can give one.
        private mutating func move(_ group: MuscleGroup, by step: Int) -> Bool {
            let totals = ReadyPrograms.sets(days, exercise: lifter.exercise)
            let sets = totals[group] ?? 0
            guard step < 0 ? sets > range(group).max : sets < range(group).min else { return false }
            let own = places(training: group)
            let open = own.filter {
                liftSets.contains(self[$0].sets + step) && keepsOthers(than: group, at: $0, by: step, totals: totals)
            }
            if let place = step < 0 ? mostSets(open) : fewestSets(open) {
                days[place.day].lifts[place.lift].sets += step
                return true
            }
            guard step < 0, let spare = own.last(where: { isSpare($0, totals: totals) }) else { return false }
            days[spare.day].lifts.remove(at: spare.lift)
            return true
        }

        private subscript(_ place: Place) -> Lift { days[place.day].lifts[place.lift] }

        private var liftSets: ClosedRange<Int> { ReadyPrograms.liftSets }

        /// The lift with the most sets, the last of a tie.
        private func mostSets(_ places: [Place]) -> Place? {
            places.reversed().max { self[$0].sets < self[$1].sets }
        }

        /// The lift with the fewest sets, the first of a tie.
        private func fewestSets(_ places: [Place]) -> Place? { places.min { self[$0].sets < self[$1].sets } }

        private func credits(at place: Place) -> [(MuscleGroup, Double)] {
            lifter.exercise(self[place].exercise).map { MuscleCredits($0).groups.map { ($0.0, $0.1) } } ?? []
        }

        private func places(training group: MuscleGroup) -> [Place] {
            days.indices.flatMap { day in days[day].lifts.indices.map { Place(day: day, lift: $0) } }
                .filter { credits(at: $0).contains { $0.0 == group && $0.1 == MuscleCredits.primary } }
        }

        /// Whether changing the lift by `change` sets leaves every other muscle in its range.
        private func keepsOthers(
            than group: MuscleGroup?, at place: Place, by change: Int, totals: [MuscleGroup: Double]
        ) -> Bool {
            credits(at: place).filter { $0.0 != group }.allSatisfy { other, credit in
                let after = (totals[other] ?? 0) + credit * Double(change)
                return change < 0 ? after >= range(other).min : after <= range(other).max
            }
        }

        /// A lift at its fewest sets whose day and muscles can do without it.
        private func isSpare(_ place: Place, totals: [MuscleGroup: Double]) -> Bool {
            let lift = self[place]
            return lift.sets <= liftSets.lowerBound && days[place.day].lifts.count > ReadyPrograms.dayLifts
                && keepsOthers(than: nil, at: place, by: -lift.sets, totals: totals)
        }
    }
}
