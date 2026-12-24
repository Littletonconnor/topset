// The kinds of cardio a lifter can start: what each is called, where it sits in
// the list, the names it is found by and what the phone can measure of it.

/// One of the 18 kinds of cardio on the Cardio sheet. Its raw value is the
/// catalog exercise it is logged as.
public enum CardioActivity: String, CaseIterable, Codable, Sendable, Identifiable {
    case outdoorRun = "outdoor-run"
    case outdoorWalk = "walk"
    case treadmillRun = "treadmill-run"
    case treadmillWalk = "treadmill-walk"
    case hike
    case spinClass = "spin-bike"
    case stationaryBike = "stationary-bike"
    case airBike = "assault-bike"
    case outdoorRide = "outdoor-cycling"
    case rower = "rowing-machine"
    case elliptical
    case stairClimber = "stair-climber"
    case skiErg = "ski-erg"
    case jumpRope = "jump-rope"
    case hiitClass = "hiit-class"
    case danceClass = "dance-class"
    case boxing = "heavy-bag"
    case poolSwim = "swimming"

    /// The list's headings, in order.
    public enum Group: String, CaseIterable, Sendable, Identifiable {
        case onFoot, bikes, machines, classes, water

        public var id: String { rawValue }

        public var title: String {
            switch self {
            case .onFoot: "On foot"
            case .bikes: "Bikes"
            case .machines: "Machines"
            case .classes: "Classes"
            case .water: "Water"
            }
        }
    }

    /// What the phone tracks while it is under way.
    public enum Measure: Sendable {
        /// Distance, climb and the route outside.
        case gps
        /// A treadmill's distance, from steps and the lifter's stride.
        case steps
        /// Time, with heart rate from what the lifter wears.
        case time
    }

    public var id: String { rawValue }
    public var exerciseID: String { rawValue }

    /// "Spin class".
    public var title: String { facts.title }
    public var group: Group { facts.group }

    public var measure: Measure {
        switch self {
        case .outdoorRun, .outdoorWalk, .hike, .outdoorRide: .gps
        case .treadmillRun, .treadmillWalk: .steps
        default: .time
        }
    }

    public var family: CardioFamily { CardioExercises.family(rawValue) ?? .other }
    /// Runs, walks and hikes: they count steps, and have a mile time and records.
    public var isOnFoot: Bool { group == .onFoot }
    /// A walk or a hike.
    public var isWalk: Bool { family == .walk }
    public var isTreadmill: Bool { measure == .steps }
    /// Only a watch reads a pulse in the water, so a swim shows time alone.
    public var isInWater: Bool { group == .water }

    /// What it tracks, in a few words, under its name.
    public var line: String {
        switch measure {
        case .gps: "Distance from GPS"
        case .steps: "Distance from steps"
        case .time: isInWater ? "Time" : "Time and heart rate"
        }
    }

    /// The scale of the distance its display shows, which the lifter can type once it
    /// ends; nil where the phone measures it or there is none worth keeping.
    public var typedDistance: DistanceUnit? {
        switch self {
        case .rower, .skiErg, .poolSwim: .metres
        case .stationaryBike, .airBike, .elliptical: .long
        default: nil
        }
    }

    /// The SF Symbol for it, in the bar above the tabs.
    public var symbol: String {
        switch self {
        case .outdoorRun: "figure.run"
        case .outdoorWalk: "figure.walk"
        case .treadmillRun: "figure.run.treadmill"
        case .treadmillWalk: "figure.walk.treadmill"
        case .hike: "figure.hiking"
        case .spinClass, .stationaryBike, .airBike: "figure.indoor.cycle"
        case .outdoorRide: "figure.outdoor.cycle"
        case .rower: "figure.rower"
        case .elliptical: "figure.elliptical"
        case .stairClimber: "figure.stair.stepper"
        case .skiErg: "figure.skiing.crosscountry"
        case .jumpRope: "figure.jumprope"
        case .hiitClass: "figure.highintensity.intervaltraining"
        case .danceClass: "figure.dance"
        case .boxing: "figure.boxing"
        case .poolSwim: "figure.pool.swim"
        }
    }

    /// The kinds whose names, or other names, hold every word typed. "peloton" finds Spin class.
    public static func matching(_ search: String) -> [CardioActivity] {
        let typed = search.lowercased().split(separator: " ")
        guard !typed.isEmpty else { return allCases }
        return allCases.filter { kind in
            let names = ([kind.title, kind.group.title] + kind.facts.aliases).flatMap {
                $0.lowercased().split(whereSeparator: { $0 == " " || $0 == "-" })
            }
            return typed.allSatisfy { word in names.contains { $0.hasPrefix(word) } }
        }
    }

    /// How long away the app can be, in seconds, before a class or ride it closed on
    /// is taken to be over: longer than any class.
    static let longestAway = 3.0 * 3600

    /// Whether it kept going while the app was closed. On foot the steps say; a class or a ride has none to go by.
    public func keptGoing(away seconds: Double, steps: Int?) -> Bool {
        isOnFoot ? RunTrack.keptGoing(away: seconds, steps: steps) : seconds <= Self.longestAway
    }

    /// The fastest a fix may say it is going, in metres a second. A quick descent on a bike passes any runner.
    public var fastestSpeed: Double { self == .outdoorRide ? 30 : RunTrack.fastestSpeed }
}

extension CardioActivity {
    private struct Facts {
        let title: String
        let group: Group
        /// Other names people know it by, and the brands and classes it covers.
        let aliases: [String]

        init(_ title: String, _ group: Group, _ aliases: [String]) {
            self.title = title
            self.group = group
            self.aliases = aliases
        }
    }

    private var facts: Facts {
        switch self {
        case .outdoorRun: Facts("Outdoor run", .onFoot, ["running", "jog", "jogging", "5k", "10k", "trail"])
        case .outdoorWalk: Facts("Outdoor walk", .onFoot, ["walking", "stroll", "dog"])
        case .treadmillRun: Facts("Treadmill run", .onFoot, ["running", "indoor", "jog", "jogging"])
        case .treadmillWalk: Facts("Treadmill walk", .onFoot, ["walking", "indoor", "incline", "12-3-30"])
        case .hike: Facts("Hike", .onFoot, ["hiking", "ruck", "rucking", "trail"])
        case .spinClass:
            Facts("Spin class", .bikes, ["spinning", "peloton", "soulcycle", "indoor cycling", "cycle", "bike"])
        case .stationaryBike: Facts("Stationary bike", .bikes, ["exercise", "indoor cycling", "recumbent", "upright"])
        case .airBike: Facts("Air bike", .bikes, ["assault", "echo", "fan", "airdyne"])
        case .outdoorRide: Facts("Outdoor ride", .bikes, ["bike", "cycling", "bicycle", "road", "gravel", "mountain"])
        case .rower: Facts("Rower", .machines, ["rowing", "machine", "erg", "concept2", "hydrow"])
        case .elliptical: Facts("Elliptical", .machines, ["cross trainer", "arc trainer"])
        case .stairClimber: Facts("Stair climber", .machines, ["stairmaster", "stairs", "step mill", "stepper"])
        case .skiErg: Facts("Ski erg", .machines, ["skierg", "skiing", "concept2"])
        case .jumpRope: Facts("Jump rope", .machines, ["skipping", "skip", "double unders"])
        case .hiitClass:
            Facts(
                "HIIT class", .classes,
                ["intervals", "bootcamp", "circuit", "orangetheory", "f45", "barry's", "crossfit", "cardio"])
        case .danceClass: Facts("Dance class", .classes, ["zumba", "dancing", "barre", "aerobics", "cardio"])
        case .boxing: Facts("Boxing", .classes, ["kickboxing", "bag", "heavy bag", "muay thai", "class"])
        case .poolSwim: Facts("Pool swim", .water, ["swimming", "laps", "lap", "open water"])
        }
    }
}
