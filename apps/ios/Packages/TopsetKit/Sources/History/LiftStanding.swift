import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// Where a lift stands, worked out ahead of drawing: the
/// lifter's level, what each level takes and who else is on it.
struct LiftStanding: Equatable, Identifiable {
    enum Reading: Equatable {
        /// `from` is the level they were on until today, when today moved them up.
        case level(LiftLevel.Reading, set: LiftStrength.LevelSet, from: LiftLevel.Level?)
        /// Their sex or body weight is missing.
        case details
        /// One tap on how hard a set was gives the level.
        case rate(OwnStrength.Unrated)
        /// No set in the last 6 months is short and hard enough.
        case hardSet
        /// A lift without levels, or a lifter who has none.
        case gains
    }

    /// A catalog slug.
    let id: String
    let name: String
    let own: OwnStrength.Lift?
    let reading: Reading
    /// The levels, the lowest first; empty for a lift without them.
    let bars: [RackBar]
    /// The est. max each of them starts at, in pounds; empty until the lifter's details are known.
    let lines: [Double]
    /// Everyone on the lift, the lifter first.
    let rows: [StrengthRowRecord]

    init(_ id: String, own: OwnStrength.Lift?, details: LifterDetails, tab: FriendsTabRecord) {
        self.id = id
        self.own = own
        name = Catalog.name(id)
        let reading = Self.reading(id, own: own, details: details)
        self.reading = reading
        bars = reading == .gains ? [] : StrengthBars.bars(for: id, lifter: details.lifter)
        lines =
            reading == .gains ? [] : details.lifter.flatMap { LiftLevel.thresholds(id, lifter: $0) } ?? []
        let me = tab.people.first(where: \.me)
        var level: String?
        if case .level(let now, _, _) = reading { level = now.level.rawValue }
        rows = Self.rows(
            StrengthRowRecord(
                athleteID: me?.athleteID ?? Self.alone, displayName: me?.displayName ?? details.name, me: true,
                level: level, gainPct: own?.gain, gainLb: own?.gainLb),
            sent: Self.board(id, tab: tab))
    }

    static func reading(_ id: String, own: OwnStrength.Lift?, details: LifterDetails) -> Reading {
        guard LiftLevel.lifts.contains(id), !details.hasNoLevels else { return .gains }
        guard let lifter = details.lifter else { return .details }
        guard let set = own?.levelSet, let now = LiftLevel.reading(id, e1rmLb: set.e1rmLb, lifter: lifter) else {
            return own?.ask.map(Reading.rate) ?? .hardSet
        }
        let before = own?.before.flatMap { LiftLevel.reading(id, e1rmLb: $0.e1rmLb, lifter: lifter)?.level }
        return .level(now, set: set, from: before.flatMap { $0 < now.level ? $0 : nil })
    }

    /// Who the lifter is on the rack before they have an account or a friend.
    static let alone = "me"

    private static func board(_ id: String, tab: FriendsTabRecord) -> [StrengthRowRecord] {
        (tab.strength + (tab.gains ?? [])).first { $0.exerciseID == id }?.rows ?? []
    }

    /// The lifter's row from this phone, then friends' in the server's order.
    private static func rows(_ me: StrengthRowRecord, sent: [StrengthRowRecord]) -> [StrengthRowRecord] {
        var mine = me
        // An older history can be on the server alone.
        if me.gainPct == nil, let saved = sent.first(where: \.me) {
            mine.gainPct = saved.gainPct
            mine.gainLb = saved.gainLb
        }
        return [mine] + sent.filter { !$0.me }
    }

    var friends: [StrengthRowRecord] { rows.filter { !$0.me } }

    /// The lifter's place on the rack.
    var level: Int? {
        guard case .level(let now, _, _) = reading else { return nil }
        return LiftLevel.Level.allCases.firstIndex(of: now.level)
    }

    /// "Est. max 266 lb": the number the level is judged by.
    var ownMax: String? {
        guard case .level(_, let set, _) = reading else { return nil }
        return String(localized: "Est. max \(loadLabel(set.e1rmLb, whole: true))")
    }

    /// Everyone with a level, the lifter first.
    var standers: [LevelStander] {
        rows.compactMap { row in
            row.level.flatMap(LiftLevel.Level.init(rawValue:)).flatMap(LiftLevel.Level.allCases.firstIndex)
                .map { LevelStander(id: row.athleteID, level: $0) }
        }
    }

    func people(on level: Int) -> [StrengthRowRecord] {
        let name = LiftLevel.Level.allCases[level].rawValue
        return rows.filter { $0.level == name }
    }
}

/// Everything a standing is worked out from, so a view works it out again only when one of them changes.
struct StandingInputs: Equatable {
    let own: OwnStrength?
    let name: String?
    let sex: String?
    let birthYear: Int?
    /// Which copy of the friends' levels it was.
    let friends: Int?

    init(own: OwnStrength?, athlete: Athlete?, friends: Int? = nil) {
        self.own = own
        name = athlete?.displayName
        sex = athlete?.sex
        birthYear = athlete?.birthYear
        self.friends = friends
    }

    var details: LifterDetails {
        LifterDetails(name: name ?? "", sex: sex, bodyweightLb: own?.bodyweightLb, birthYear: birthYear)
    }
}

/// What a level compares: the lifter's sex, body weight and age.
struct LifterDetails: Equatable {
    /// The lifter's own, for the initial on their face.
    let name: String
    let sex: String?
    let bodyweightLb: Double?
    let birthYear: Int?
    let year: Int

    init(name: String = "", sex: String? = nil, bodyweightLb: Double? = nil, birthYear: Int? = nil, year: Int? = nil) {
        self.name = name
        self.sex = sex
        self.bodyweightLb = bodyweightLb
        self.birthYear = birthYear
        self.year = year ?? Calendar.current.component(.year, from: .now)
    }

    var age: Int? { birthYear.map { year - $0 } }

    /// Levels are set for women and men, so someone who is neither has gains instead.
    var hasNoLevels: Bool { sex != nil && LiftLevel.Scale(sex: sex) == nil }

    var lifter: LiftLevel.Lifter? {
        guard let scale = LiftLevel.Scale(sex: sex), let bodyweightLb else { return nil }
        return LiftLevel.Lifter(scale: scale, bodyweightLb: bodyweightLb, age: age)
    }
}
