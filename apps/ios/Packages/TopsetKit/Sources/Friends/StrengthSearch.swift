import Store
import Training

/// What search on the Strength screen finds, apart from the view so it is tested.
enum StrengthSearch {
    /// Lifts shown before typing.
    static let lately = 4
    /// Rows from the catalog: past this many, another letter finds it sooner than scrolling.
    static let most = 40

    struct Results: Equatable {
        /// The lifter's own lifts that match, best match first.
        var own: [OwnStrength.Lift] = []
        var more: [CatalogExercise] = []
    }

    static func results(_ query: String, own: [OwnStrength.Lift]) -> Results {
        let mine = Dictionary(own.map { ($0.id, $0) }) { first, _ in first }
        let logged = Catalog.search(query, in: own.compactMap { Catalog.exercise($0.id) })
        let rest = Catalog.search(query).lazy.filter { mine[$0.id] == nil && OwnStrength.compares($0) }
        return Results(own: logged.compactMap { mine[$0.id] }, more: Array(rest.prefix(most)))
    }

    /// Where to start with nothing logged: the lifts that have levels, by name.
    static var withLevels: [CatalogExercise] {
        LiftLevel.lifts.compactMap { Catalog.exercise($0) }.sorted { $0.name < $1.name }
    }

    /// How many of the lifter's lifts train each muscle, leaving out the ones they never do.
    static func muscles(_ own: [OwnStrength.Lift]) -> [(muscle: MuscleFilter, count: Int)] {
        MuscleFilter.allCases.filter { $0 != .all }.compactMap { muscle in
            let count = lifts(own, under: muscle).count
            return count > 0 ? (muscle, count) : nil
        }
    }

    static func lifts(_ own: [OwnStrength.Lift], under muscle: MuscleFilter) -> [OwnStrength.Lift] {
        own.filter { lift in Catalog.exercise(lift.id).map { muscle.includes($0.primaryMuscles) } ?? false }
    }
}
