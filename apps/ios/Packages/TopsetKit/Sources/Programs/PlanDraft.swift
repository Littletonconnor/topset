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

    /// An empty plan for the builder: four days, double progression, a deload
    /// in week 6. A new lifter gets no planned deload: they deload when lifts stall.
    static func blank(goal: Goal, experience: Experience, startingLoad: @escaping (String) -> Double?) -> PlanDraft {
        let deload = experience == .new ? nil : PlanDeload(weeks: [6])
        let plan = ProgramSpec(
            name: "", goal: goal.rawValue, weeks: 8, deload: deload, progression: .double(), days: [])
        let draft = PlanDraft(plan: plan, original: nil, experience: experience, startingLoad: startingLoad)
        draft.setWeekdays([.mon, .wed, .thu, .sat])
        return draft
    }

    /// A new plan that starts as a copy of a program's latest version, named "… 2".
    /// Logged workouts, versions and this-week-only changes stay with the original.
    static func copy(
        of program: Program, experience: Experience, startingLoad: @escaping (String) -> Double?
    ) -> PlanDraft? {
        guard var plan = program.current?.plan else { return nil }
        plan.name = String("\(program.name) 2".prefix(60))
        plan.startOn = nil
        return PlanDraft(plan: plan, original: nil, experience: experience, startingLoad: startingLoad)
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
    var isComplete: Bool { !isNameless && isFilled }

    /// Every day has an exercise. The builder saves it: a name left blank is filled in.
    var isFilled: Bool { !plan.days.isEmpty && plan.days.allSatisfy { !$0.prescriptions.isEmpty } }

    private var isNameless: Bool { plan.name.trimmingCharacters(in: .whitespaces).isEmpty }

    /// The name, or the one it gets when left blank.
    var displayName: String { isNameless ? suggestedName : plan.name }

    /// "8-week strength": what a program left without a name is called.
    var suggestedName: String {
        switch goal {
        case .strength: String(localized: "\(plan.weeks)-week strength")
        case .muscle: String(localized: "\(plan.weeks)-week muscle")
        case .general: String(localized: "\(plan.weeks)-week program")
        }
    }

    /// The name `nameIfBlank` gave, so it follows a new length or goal until the lifter types their own.
    @ObservationIgnored private var filledName: String?

    func nameIfBlank() {
        guard isNameless || plan.name == filledName else { return }
        filledName = suggestedName
        plan.name = suggestedName
    }

    var weekdays: [Weekday] { plan.days.compactMap(\.weekday).sorted() }

    func day(_ key: String) -> ProgramDay? {
        plan.days.first { $0.dayKey == key }
    }

    func dayIndex(_ key: String) -> Int? {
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
        let weekday = plan.schedule == .anyDays ? nil : free.first
        plan.days.append(ProgramDay(dayKey: key, name: name, weekday: weekday, prescriptions: []))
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
        guard plan.schedule == .setDays else { return }
        plan.days.sort { ($0.weekday?.number ?? 8) < ($1.weekday?.number ?? 8) }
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
