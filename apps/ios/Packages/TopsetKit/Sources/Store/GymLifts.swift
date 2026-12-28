import Synchronization
import Training

/// The lifts in the lifter's gym: every one its equipment loads, but for those
/// they took out. Search, swaps and new programs offer only these. Past
/// workouts, a running program and the lifter's own exercises keep all of theirs.
public struct GymLifts: Hashable, Sendable {
    /// Everything the gym has (`Gym.kit`).
    public private(set) var kit: Set<String>
    /// What the lifter took out, by id.
    public private(set) var removed: Set<String>

    public init(kit: Set<String> = Gym.commercialKit, removed: Set<String> = []) {
        self.kit = kit
        self.removed = removed
    }

    /// A gym's lifts, or every lift for a lifter without one yet.
    public init(_ gym: Gym?) {
        self = gym?.lifts ?? GymLifts()
    }

    /// The equipment each lift can't do without, read once: asking about all 1,800 then costs under a millisecond.
    private static let needs: [String: [String]] = Dictionary(
        Catalog.all.map { ($0.id, GymGear.missing($0.equipment, owned: [])) },
        uniquingKeysWith: { first, _ in first })

    /// The exercises each piece of equipment is for.
    private static let uses: [String: [CatalogExercise]] = Catalog.all.reduce(into: [:]) { uses, exercise in
        for piece in needs[exercise.id, default: []] { uses[piece, default: []].append(exercise) }
    }

    /// Whether the lift is in the gym. The lifter's own always are.
    public func has(_ id: String) -> Bool {
        guard let needs = Self.needs[id] else { return true }
        return !removed.contains(id) && needs.allSatisfy(kit.contains)
    }

    // MARK: Taking out and adding back

    /// Takes lifts out. Equipment nothing left uses goes with them, so a gym
    /// without its Smith lifts has no Smith machine either. That equipment
    /// then stands for its lifts: turning it on again brings them back.
    public mutating func remove(_ ids: Set<String>) {
        removed.formUnion(ids)
        let idle = Set(ids.flatMap { Self.needs[$0, default: []] }).filter { piece in
            kit.contains(piece) && !Self.uses[piece, default: []].contains { has($0.id) }
        }
        guard !idle.isEmpty else { return }
        kit.subtract(idle)
        removed.subtract(idle.flatMap { Self.uses[$0, default: []].map(\.id) })
    }

    /// Adds lifts back, with the equipment they need. The other lifts that
    /// equipment is for stay out: the lifter asked for these.
    public mutating func add(_ ids: Set<String>) {
        removed.subtract(ids)
        let pieces = Set(ids.flatMap { Self.needs[$0, default: []] }).subtracting(kit)
        guard !pieces.isEmpty else { return }
        kit.formUnion(pieces)
        let others = pieces.flatMap { Self.uses[$0, default: []] }.filter { $0.isLift && !ids.contains($0.id) }
        removed.formUnion(others.map(\.id).filter(has))
    }

    // MARK: Lists

    /// The gym's lifts for a muscle, in catalog order.
    public func list(_ muscle: MuscleFilter = .all) -> [CatalogExercise] {
        Self.kept.withLock { kept in
            if let kept, kept.gym == self { return kept.lists[muscle, default: []] }
            let ids = Set(Catalog.lifts.lazy.map(\.id).filter(has))
            let isWhole = ids.count == Catalog.lifts.count
            let lists = MuscleFilter.allCases.map { muscle in
                (muscle, isWhole ? muscle.catalog : muscle.catalog.filter { ids.contains($0.id) })
            }
            kept = Lists(gym: self, lists: Dictionary(uniqueKeysWithValues: lists))
            return kept?.lists[muscle] ?? []
        }
    }

    /// The last gym asked about, listed once: a screen asks for each muscle in turn.
    private static let kept = Mutex<Lists?>(nil)

    private struct Lists: Sendable {
        let gym: GymLifts
        let lists: [MuscleFilter: [CatalogExercise]]
    }

    /// What a search among the gym's lifts finds.
    public struct Found: Hashable, Sendable {
        /// The lifts to offer.
        public var lifts: [CatalogExercise] = []
        /// When nothing in the gym matches: the lifts taken out that do, to add back.
        public var removed: [CatalogExercise] = []

        public init() {}

        init(lifts: [CatalogExercise], removed: [CatalogExercise]) {
            self.lifts = lifts
            self.removed = removed
        }

        /// The same without one lift, such as the one being swapped out.
        public func without(_ id: String) -> Found {
            Found(lifts: lifts.filter { $0.id != id }, removed: removed.filter { $0.id != id })
        }
    }

    /// Searches the lifter's own exercises, then the gym's. A lift they took out
    /// shows only when nothing they kept matches, and only for its own name.
    public func search(_ query: String, own: [CatalogExercise] = []) -> Found {
        let lifts = Catalog.search(query, in: own + list())
        guard lifts.isEmpty else { return Found(lifts: lifts, removed: []) }
        let out = Catalog.lifts.filter { !has($0.id) }
        return Found(lifts: [], removed: out.isEmpty ? [] : Catalog.search(query, in: out, closest: false))
    }
}

extension Gym {
    /// Which lifts the gym has. Setting it changes its equipment only when that differs, so a gym with everything
    /// goes on having everything.
    public var lifts: GymLifts {
        get { GymLifts(kit: kit, removed: Set(removedExercises)) }
        set {
            if newValue.kit != kit { kit = newValue.kit }
            let ids = newValue.removed.sorted()
            if ids != removedExercises { removedExercises = ids }
        }
    }
}
