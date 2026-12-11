import Contracts
import Foundation
import Observation
import Store
import SwiftUI
import Training

/// A plan being built or edited. Nothing touches the database until Save:
/// building, editing and editing an AI's draft before accepting all change
/// this copy, and the review compares it with where it started.
@MainActor
@Observable
final class PlanDraft {
    /// Each edit recomputes the derived values below once, so screens read
    /// stored values instead of diffing the plan on every render.
    var plan: ProgramSpec {
        didSet { refresh() }
    }
    /// The plan as it was before editing; nil while building a new one.
    let original: ProgramSpec?
    /// The first week an edit applies to.
    var fromWeek: Int
    @ObservationIgnored let experience: Experience
    /// The load to start an exercise at, from the lifter's history.
    @ObservationIgnored let startingLoad: (String) -> Double?

    init(
        plan: ProgramSpec,
        original: ProgramSpec?,
        fromWeek: Int = 1,
        experience: Experience,
        startingLoad: @escaping (String) -> Double?
    ) {
        self.plan = plan
        self.original = original
        self.fromWeek = fromWeek
        self.experience = experience
        self.startingLoad = startingLoad
        let before = PlanVolume.weekly(original?.days ?? [], exercise: Self.input)
        volumeBefore = Dictionary(before.map { ($0.group, $0.sets) }, uniquingKeysWith: { first, _ in first })
        refresh()
    }

    /// An empty plan for the builder: four days, double progression, a deload in week 6.
    static func blank(goal: Goal, experience: Experience, startingLoad: @escaping (String) -> Double?) -> PlanDraft {
        let plan = ProgramSpec(
            name: "", goal: goal.rawValue, weeks: 8, deload: PlanDeload(weeks: [6]), progression: .double(), days: [])
        let draft = PlanDraft(plan: plan, original: nil, experience: experience, startingLoad: startingLoad)
        draft.setWeekdays([.mon, .wed, .thu, .sat])
        return draft
    }

    var goal: Goal {
        get { Goal(rawValue: plan.goal) ?? .general }
        set { plan.goal = newValue.rawValue }
    }

    /// What changed since editing began, as the review lists it.
    private(set) var changes: [DiffItem] = []
    /// The same changes by where they happen, in the order they first appear.
    private(set) var changeGroups: [ChangeGroup] = []
    /// Hard sets per muscle per week in the plan as it stands.
    private(set) var volume: [PlanVolume.Row] = []
    /// Weekly sets per muscle before editing began; empty while building.
    @ObservationIgnored let volumeBefore: [MuscleGroup: Double]

    struct ChangeGroup: Equatable {
        let location: String
        var items: [DiffItem]
    }

    /// Only the muscles whose weekly sets moved since editing began.
    private(set) var volumeChanges: [PlanVolume.Row] = []

    private static func input(_ exerciseID: String) -> ExerciseInput? {
        Catalog.exercise(exerciseID)?.input
    }

    private func refresh() {
        volume = PlanVolume.weekly(plan.days, exercise: Self.input)
        volumeChanges = volume.filter { volumeBefore[$0.group] != $0.sets }
        guard let original else { return }
        changes = PlanDiff.items(from: original, to: plan, exerciseName: Catalog.name)
        var groups: [ChangeGroup] = []
        for item in changes {
            if groups.last?.location == item.location {
                groups[groups.count - 1].items.append(item)
            } else if let index = groups.firstIndex(where: { $0.location == item.location }) {
                groups[index].items.append(item)
            } else {
                groups.append(ChangeGroup(location: item.location, items: [item]))
            }
        }
        changeGroups = groups
    }

    /// Every day has an exercise and the program has a name: it can be saved.
    var isComplete: Bool {
        !plan.name.trimmingCharacters(in: .whitespaces).isEmpty && !plan.days.isEmpty
            && plan.days.allSatisfy { !$0.prescriptions.isEmpty }
    }

    var weekdays: [Weekday] { plan.days.compactMap(\.weekday).sorted() }

    func day(_ key: String) -> ProgramDay? {
        plan.days.first { $0.dayKey == key }
    }

    private func dayIndex(_ key: String) -> Int? {
        plan.days.firstIndex { $0.dayKey == key }
    }

    // MARK: Days

    /// Matches the days to the chosen weekdays: days keep their exercises and
    /// take the weekdays in order; new days get split names; empty days go first.
    func setWeekdays(_ chosen: [Weekday]) {
        let weekdays = chosen.sorted()
        var days = plan.days
        while days.count > weekdays.count {
            let index = days.lastIndex { $0.prescriptions.isEmpty } ?? days.count - 1
            days.remove(at: index)
        }
        let names = Self.splitNames(weekdays.count)
        while days.count < weekdays.count {
            let taken = Set(days.map(\.name))
            let name = names.first { !taken.contains($0) } ?? "Day \(days.count + 1)"
            let key = PlanKeys.freeDayKey(name, taken: Set(days.map(\.dayKey)))
            days.append(ProgramDay(dayKey: key, name: name, weekday: nil, prescriptions: []))
        }
        for index in days.indices { days[index].weekday = weekdays[index] }
        plan.days = days
    }

    func addDay() {
        guard plan.days.count < 7 else { return }
        let free = Weekday.allCases.filter { !weekdays.contains($0) }
        let name = "Day \(plan.days.count + 1)"
        let key = PlanKeys.freeDayKey(name, taken: Set(plan.days.map(\.dayKey)))
        plan.days.append(ProgramDay(dayKey: key, name: name, weekday: free.first, prescriptions: []))
        sortDays()
    }

    func removeDay(_ key: String) {
        plan.days.removeAll { $0.dayKey == key }
    }

    func rename(_ key: String, to name: String) {
        guard let index = dayIndex(key) else { return }
        plan.days[index].name = String(name.prefix(24))
    }

    func setWeekday(_ key: String, _ weekday: Weekday?) {
        guard let index = dayIndex(key) else { return }
        plan.days[index].weekday = weekday
        sortDays()
    }

    private func sortDays() {
        plan.days.sort { ($0.weekday?.number ?? 8) < ($1.weekday?.number ?? 8) }
    }

    // MARK: Exercises

    func add(_ exercises: [CatalogExercise], to dayKey: String) {
        guard let index = dayIndex(dayKey) else { return }
        for exercise in exercises where plan.days[index].prescriptions.count < 15 {
            let taken = PlanKeys.slotKeys(of: plan.days).union(original.map { PlanKeys.slotKeys(of: $0.days) } ?? [])
            plan.days[index].prescriptions.append(prescription(for: exercise, dayKey: dayKey, taken: taken))
        }
    }

    func update(_ prescription: Prescription) {
        guard let at = plan.locate(prescription.slotKey) else { return }
        plan.days[at.day].prescriptions[at.slot] = prescription
    }

    func remove(_ slotKey: String) {
        guard let at = plan.locate(slotKey) else { return }
        let removed = plan.days[at.day].prescriptions.remove(at: at.slot)
        // A superset of one is no superset.
        if let letter = removed.superset {
            for index in plan.days[at.day].prescriptions.indices
            where plan.days[at.day].prescriptions[index].superset == letter {
                plan.days[at.day].prescriptions[index].superset = nil
            }
        }
    }

    func move(in dayKey: String, from source: IndexSet, to destination: Int) {
        guard let index = dayIndex(dayKey) else { return }
        plan.days[index].prescriptions.move(fromOffsets: source, toOffset: destination)
    }

    /// Swaps the exercise in a slot, keeping its sets and reps. The load comes
    /// from the new exercise's history, or is left to RPE.
    func swap(_ slotKey: String, to exercise: CatalogExercise) {
        guard var prescription = plan.prescription(slotKey) else { return }
        prescription.exerciseID = exercise.id
        prescription.target = startingLoad(exercise.id).map { .load(lb: $0) } ?? .rpe
        update(prescription)
    }

    /// Moves an exercise to the end of another day. Slots belong to their day,
    /// so it takes a new key there.
    func moveSlot(_ slotKey: String, toDay dayKey: String) {
        guard let at = plan.locate(slotKey), let target = dayIndex(dayKey), at.day != target,
            plan.days[target].prescriptions.count < 15
        else { return }
        var moved = plan.days[at.day].prescriptions.remove(at: at.slot)
        moved.superset = nil
        let taken = PlanKeys.slotKeys(of: plan.days).union(original.map { PlanKeys.slotKeys(of: $0.days) } ?? [])
        moved.slotKey = PlanKeys.nextSlotKey(dayKey: dayKey, taken: taken.union([slotKey]))
        plan.days[target].prescriptions.append(moved)
    }

    /// Pairs an exercise with the one after it, or splits the pair.
    func toggleSuperset(_ slotKey: String) {
        guard let at = plan.locate(slotKey) else { return }
        let slots = plan.days[at.day].prescriptions
        if let letter = slots[at.slot].superset {
            for index in slots.indices where slots[index].superset == letter {
                plan.days[at.day].prescriptions[index].superset = nil
            }
            return
        }
        guard at.slot + 1 < slots.count, slots[at.slot + 1].superset == nil else { return }
        let used = Set(slots.compactMap(\.superset))
        let letter = ["A", "B", "C", "D", "E", "F", "G"].first { !used.contains($0) } ?? "A"
        plan.days[at.day].prescriptions[at.slot].superset = letter
        plan.days[at.day].prescriptions[at.slot + 1].superset = letter
    }

    /// The exercise after a slot in its day, which Superset pairs it with.
    func next(after slotKey: String) -> Prescription? {
        guard let at = plan.locate(slotKey), at.slot + 1 < plan.days[at.day].prescriptions.count else { return nil }
        return plan.days[at.day].prescriptions[at.slot + 1]
    }

    /// A new exercise's plan: three sets in the goal's rep range at RPE 8,
    /// the default rest, and a load from history when there is one.
    private func prescription(for exercise: CatalogExercise, dayKey: String, taken: Set<String>) -> Prescription {
        let reps = StartingPlan.reps(goal: goal, experience: experience, mechanic: exercise.mechanic)
        return Prescription(
            slotKey: PlanKeys.nextSlotKey(dayKey: dayKey, taken: taken),
            exerciseID: exercise.id,
            sets: StartingPlan.sets,
            reps: WireRange(min: reps.min, max: reps.max),
            target: startingLoad(exercise.id).map { .load(lb: $0) } ?? .rpe,
            rpe: WireRange(min: 8, max: 8),
            restSeconds: Catalog.defaultRest(exercise.id)
        )
    }

    /// Day names for a split of n days.
    static func splitNames(_ count: Int) -> [String] {
        switch count {
        case 1: ["Full Body"]
        case 2: ["Full Body A", "Full Body B"]
        case 3: ["Full Body A", "Full Body B", "Full Body C"]
        case 4: ["Upper A", "Lower A", "Upper B", "Lower B"]
        case 5: ["Push", "Pull", "Legs", "Upper", "Lower"]
        case 6: ["Push A", "Pull A", "Legs A", "Push B", "Pull B", "Legs B"]
        default: ["Push A", "Pull A", "Legs A", "Push B", "Pull B", "Legs B", "Arms"]
        }
    }
}
