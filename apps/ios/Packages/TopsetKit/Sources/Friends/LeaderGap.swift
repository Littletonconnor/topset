/// How the lifter stands in one ranking.
enum LeaderGap: Equatable {
    /// Nobody has any yet.
    case open
    /// They lead, by this much over the next.
    case ahead(Int, of: Leaders.Person)
    case level(with: Leaders.Person)
    /// The nearest one above them.
    case behind(Int, Leaders.Person)
    /// The lifter isn't in it, so whoever leads.
    case others(lead: Leaders.Ranked)

    /// Nil with nobody ranked.
    init?(_ ranked: [Leaders.Ranked]) {
        guard let first = ranked.first else { return nil }
        if first.hasNone {
            self = .open
            return
        }
        guard let mine = ranked.first(where: \.person.me) else {
            self = .others(lead: first)
            return
        }
        if let above = ranked.last(where: { $0.count > mine.count }) {
            self = .behind(above.count - mine.count, above.person)
        } else if let next = ranked.first(where: { !$0.person.me }) {
            self =
                next.count == mine.count
                ? .level(with: next.person) : .ahead(mine.count - next.count, of: next.person)
        } else {
            self = .open
        }
    }
}
