import Contracts
import Foundation
import Training

extension ReadyProgram {
    /// What fitting reads about the lifter.
    public struct Input: Sendable {
        public var experience: Experience
        /// Nil when they never gave a birth year.
        public var age: Int?
        /// The days they train, in order.
        public var weekdays: [Weekday]
        /// Minutes a workout may take; nil for no limit.
        public var sessionMinutes: Int?
        /// The default gym's name; nil when none is set up.
        public var gymName: String?
        /// The equipment ids the gym has, as `Gym.kit` lists them.
        public var kit: Set<String>
        /// Lifts the lifter took out of their gym.
        public var removed: Set<String>
        /// Movement patterns the lifter's limits rule out: "vertical_push" for a sore shoulder.
        public var avoid: Set<String>
        /// Up to two muscles to bring up, when the lifter asks for them.
        public var focus: [BlockChoices.Focus] = []
        /// How long the block runs, its last week a deload.
        public var weeks = BlockChoices.defaultWeeks

        public init(
            experience: Experience, weekdays: [Weekday], sessionMinutes: Int? = nil, gymName: String? = nil,
            kit: Set<String> = Gym.commercialKit, removed: Set<String> = [], avoid: Set<String> = []
        ) {
            self.experience = experience
            self.weekdays = weekdays.sorted()
            self.sessionMinutes = sessionMinutes
            self.gymName = gymName
            self.kit = kit
            self.removed = removed
            self.avoid = avoid
        }

        /// The lifter's own answers from setup and Settings, and a full gym when they set none up.
        public init(athlete: Athlete?) {
            let gym = athlete?.defaultGym
            let lifts = GymLifts(gym)
            self.init(
                experience: athlete?.experience ?? .intermediate, weekdays: athlete?.trainingDays ?? [],
                sessionMinutes: athlete?.sessionMinutes, gymName: gym?.name,
                kit: lifts.kit, removed: lifts.removed,
                avoid: Set(Swaps.avoidedPatterns((athlete?.limits ?? []).map { ($0.area, $0.note) })))
            age = athlete?.birthYear.map { Calendar.current.component(.year, from: .now) - $0 }
        }

        /// It is in the gym and no limit rules it out.
        func canDo(_ id: String) -> Bool {
            guard !removed.contains(id), let exercise = Catalog.exercise(id) else { return false }
            return GymGear.missing(exercise.equipment, owned: kit).isEmpty
                && !(exercise.movementPattern.map(avoid.contains) ?? false)
        }

        /// The same lifter with the equipment a program is written for: someone who picks Just Bands gets
        /// bands, whatever their gym has.
        public func using(_ program: ReadyPrograms.Program) -> Input {
            guard let kit = program.kit else { return self }
            var input = self
            input.kit = GymGear.full(kit, items: EquipmentList.items)
            return input
        }

        /// The muscles this lifter can bring up: ones their equipment has a lift for that doesn't tire
        /// another muscle as much. A bar alone trains the rear delts only through heavy rows.
        public var focusChoices: [BlockChoices.Focus] {
            BlockChoices.Focus.allCases.filter { choice in
                choice.muscles.allSatisfy { muscle in
                    let lead = ReadyPrograms.focusLifts[muscle]
                    return ([lead].compactMap(\.self) + (lead.flatMap { ReadyProgram.library.lifts[$0]?.swaps } ?? []))
                        .contains {
                            guard canDo($0), let lift = Catalog.exercise($0)?.input else { return false }
                            let main = MuscleCredits(lift).groups.filter { $0.1 == MuscleCredits.primary }
                            return main.count == 1 && lift.primaryMuscles.contains(muscle.rawValue)
                        }
                }
            }
        }

        var lifter: ReadyPrograms.Lifter {
            ReadyPrograms.Lifter(
                experience: experience, exercise: { Catalog.exercise($0)?.input }, canDo: { canDo($0) })
        }
    }
}
